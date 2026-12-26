import 'dart:math';

import 'actions/match_action.dart';
import 'match_engine.dart';
import 'models/element_type.dart';
import 'models/match_models.dart';

class _AiProfile {
  const _AiProfile({
    required this.blockChance,
    required this.fuseChance,
    required this.trapChance,
    required this.shadowCounterChance,
    required this.smartTrapPick,
    required this.smartAttackFilter,
  });

  final double blockChance;
  final double fuseChance;
  final double trapChance;
  final double shadowCounterChance;
  final bool smartTrapPick;
  final bool smartAttackFilter;
}

/// Pure Dart tactical AI supporting `easy`, `normal`, and `hard` profiles.
/// Also powers the 15-second PvP bot fallback seamlessly.
class DuelAi {
  DuelAi._();

  static const Map<AiDifficulty, _AiProfile> _profiles = {
    AiDifficulty.easy: _AiProfile(
      blockChance: 0.25,
      fuseChance: 0.35,
      trapChance: 0.30,
      shadowCounterChance: 0.25,
      smartTrapPick: false,
      smartAttackFilter: false,
    ),
    AiDifficulty.normal: _AiProfile(
      blockChance: 0.65,
      fuseChance: 0.65,
      trapChance: 0.55,
      shadowCounterChance: 0.55,
      smartTrapPick: true,
      smartAttackFilter: true,
    ),
    AiDifficulty.hard: _AiProfile(
      blockChance: 1.0,
      fuseChance: 1.0,
      trapChance: 0.85,
      shadowCounterChance: 1.0,
      smartTrapPick: true,
      smartAttackFilter: true,
    ),
  };

  /// Computes the next single `MatchAction` for `side` (typically `PlayerSide.enemy`).
  static MatchAction nextAction(
    MatchState state, {
    PlayerSide side = PlayerSide.enemy,
    AiDifficulty difficulty = AiDifficulty.easy,
    Random? random,
  }) {
    final rng = random ?? Random();
    final prof = _profiles[difficulty]!;

    // 1. Chain reaction decision
    if (state.chain != null) {
      return _chooseChainAction(state, side, prof, rng);
    }

    final me = state.sideOf(side);
    final opp = state.sideOf(side.opponent);

    // 2. Spend AP (Fuse / Summon / Set Trap)
    if (state.apRemaining > 0) {
      // Consider On-Board Fusion
      if (state.config.allowFusion) {
        final coreLanes = <int>[
          for (var i = 0; i < 3; i++)
            if (me.units[i] != null && !me.units[i]!.isFusion) i,
        ];
        if (coreLanes.length >= 2 && rng.nextDouble() < prof.fuseChance) {
          final a = coreLanes[0];
          final b = coreLanes[1];
          final oppAtkA = opp.units[a]?.atk ?? 0;
          final oppAtkB = opp.units[b]?.atk ?? 0;
          final targetLane =
              (rng.nextDouble() < prof.blockChance && oppAtkA >= oppAtkB)
              ? a
              : b;
          final sourceLane = targetLane == a ? b : a;
          return FuseAction(
            side,
            sourceLane: sourceLane,
            targetLane: targetLane,
          );
        }
      }

      if (me.hand.isNotEmpty) {
        final emptyLanes = <int>[
          for (var i = 0; i < 3; i++)
            if (me.units[i] == null) i,
        ];
        final emptyTrap = me.traps.indexWhere((t) => t == null);

        // Maybe set a trap
        if (state.config.allowTraps &&
            emptyTrap != -1 &&
            me.trapCount == 0 &&
            (me.unitCount >= 1 || state.apRemaining == 1) &&
            rng.nextDouble() < prof.trapChance) {
          final handIdx = prof.smartTrapPick
              ? _pickPreferredTrapHandIndex(me.hand)
              : rng.nextInt(me.hand.length);
          return SetTrapAction(side, handIndex: handIdx, trapSlot: emptyTrap);
        }

        // Summon to an empty lane
        if (emptyLanes.isNotEmpty) {
          var lane = emptyLanes[rng.nextInt(emptyLanes.length)];
          if (rng.nextDouble() < prof.blockChance) {
            final threats = emptyLanes
                .where((i) => opp.units[i] != null)
                .toList()
              ..sort((x, y) => opp.units[y]!.atk.compareTo(opp.units[x]!.atk));
            if (threats.isNotEmpty) lane = threats.first;
          }
          final handIdx = rng.nextInt(me.hand.length);
          return SummonAction(side, handIndex: handIdx, lane: lane);
        }

        // Fallback: fill second trap slot if board is full
        if (state.config.allowTraps &&
            emptyTrap != -1 &&
            rng.nextDouble() < prof.trapChance) {
          return SetTrapAction(side, handIndex: 0, trapSlot: emptyTrap);
        }
      }
    }

    // 3. Attacks (never on Turn 1!)
    if (state.turn > 1) {
      for (var lane = 0; lane < 3; lane++) {
        final attacker = me.units[lane];
        if (attacker == null || attacker.hasAttacked) continue;

        final defender = opp.units[lane];
        if (defender == null || attacker.ability?.name == 'direct') {
          return AttackAction(side, lane: lane);
        }

        final kills = attacker.atk >= defender.hp;
        final survives = attacker.hp > defender.atk;
        final shouldAttack = !prof.smartAttackFilter
            ? (kills || survives || rng.nextDouble() < 0.4)
            : ((kills && survives) ||
                  (kills && (defender.isFusion || defender.atk >= attacker.atk)) ||
                  (survives && attacker.atk >= 3));

        if (shouldAttack) {
          return AttackAction(side, lane: lane);
        }
      }
    }

    return EndTurnAction(side);
  }

  static MatchAction _chooseChainAction(
    MatchState state,
    PlayerSide side,
    _AiProfile prof,
    Random rng,
  ) {
    final chain = state.chain!;
    final usable = MatchEngine.usableTrapIndices(state, side);
    if (usable.isEmpty) return ChainPassAction(side);

    final traps = state.sideOf(side).traps;
    final top = chain.links.last;

    // Countering opponent's trap with Shadow
    if (top.type == ChainLinkType.trap && top.owner != side) {
      for (final slot in usable) {
        if (traps[slot]?.element == ElementType.shadow) {
          if (rng.nextDouble() < prof.shadowCounterChance) {
            return ChainActivateTrapAction(side, trapSlot: slot);
          }
        }
      }
      return ChainPassAction(side);
    }

    // Defending against an attack
    if (side == chain.defenderSide) {
      final attacker = state.sideOf(chain.attackerSide).units[chain.lane];
      if (attacker != null) {
        final threat = chain.directLpAttack ? attacker.atk + 3 : attacker.atk;
        if (threat < 4 && state.sideOf(side).lp > 10) {
          return ChainPassAction(side);
        }
        if (!prof.smartTrapPick) {
          if (rng.nextDouble() < 0.7) {
            return ChainActivateTrapAction(
              side,
              trapSlot: usable[rng.nextInt(usable.length)],
            );
          }
          return ChainPassAction(side);
        }
        const priority = [
          ElementType.light,
          ElementType.lightning,
          ElementType.fire,
          ElementType.iron,
          ElementType.poison,
          ElementType.shadow,
        ];
        for (final el in priority) {
          for (final slot in usable) {
            if (traps[slot]?.element == el) {
              return ChainActivateTrapAction(side, trapSlot: slot);
            }
          }
        }
      }
    }

    return ChainPassAction(side);
  }

  static int _pickPreferredTrapHandIndex(List<ElementType> hand) {
    const preferred = [
      ElementType.light,
      ElementType.shadow,
      ElementType.lightning,
      ElementType.fire,
    ];
    for (final el in preferred) {
      final idx = hand.indexOf(el);
      if (idx != -1) return idx;
    }
    return 0;
  }
}
