import 'dart:math';

import '../data/elements_catalog.dart';
import '../data/fusions_catalog.dart';
import 'actions/match_action.dart';
import 'events/match_event.dart';
import 'models/element_type.dart';
import 'models/match_models.dart';
import 'modifiers/rule_modifier.dart';

/// Immutable output of a single deterministic engine transition.
class EngineResult {
  const EngineResult({
    required this.nextState,
    this.events = const [],
    this.error,
  });

  final MatchState nextState;
  final List<MatchEvent> events;
  final String? error;

  bool get isOk => error == null;
}

/// 100% Pure Dart deterministic rules engine for Chain Fusion.
/// Zero Flutter dependencies: reusable identically in local AI, tests, and PvP.
class MatchEngine {
  MatchEngine._();

  static const int maxChainLinks = 5;

  /// Creates a fresh match with symmetric Turn 1 resources:
  /// Player starts with 4 cards; Enemy starts with 3 and draws 4th on Enemy Turn 1.
  static MatchState createMatch({
    MatchConfig config = const MatchConfig(),
    List<ElementType>? playerDeck,
    List<ElementType>? enemyDeck,
    List<ElementType>? playerOpeningHand,
    List<ElementType>? enemyOpeningHand,
    int? seed,
  }) {
    final rng = Random(seed);
    final pDeck = List<ElementType>.from(
      playerDeck ?? ElementsCatalog.buildStarterDeck(),
    );
    final eDeck = List<ElementType>.from(
      enemyDeck ?? ElementsCatalog.buildStarterDeck(),
    );
    if (playerOpeningHand == null) pDeck.shuffle(rng);
    if (enemyOpeningHand == null) eDeck.shuffle(rng);

    final pHand = <ElementType>[];
    final eHand = <ElementType>[];

    if (playerOpeningHand != null) {
      pHand.addAll(playerOpeningHand);
    } else {
      for (var i = 0; i < 4 && pDeck.isNotEmpty; i++) {
        pHand.add(pDeck.removeLast());
      }
    }

    if (enemyOpeningHand != null) {
      eHand.addAll(enemyOpeningHand);
    } else {
      for (var i = 0; i < 3 && eDeck.isNotEmpty; i++) {
        eHand.add(eDeck.removeLast());
      }
    }

    return MatchState(
      config: config,
      turn: 1,
      activeSide: PlayerSide.player,
      apRemaining: config.apPerTurn,
      nextUid: 1,
      player: PlayerState(
        lp: config.playerStartingLp,
        maxLp: config.playerStartingLp,
        deck: pDeck,
        hand: pHand,
        units: [null, null, null],
        traps: [null, null],
      ),
      enemy: PlayerState(
        lp: config.enemyStartingLp,
        maxLp: config.enemyStartingLp,
        deck: eDeck,
        hand: eHand,
        units: [null, null, null],
        traps: [null, null],
      ),
    );
  }

  /// Returns trap slot indices (0 or 1) that `side` may legally activate in the
  /// current open Chain:
  /// - Defender may open ANY trap in response to the initial attack (link 0).
  /// - Either side may open 🌑 Shadow (`ElementType.shadow`) to negate the
  ///   opponent's most recent link (attack or trap).
  static List<int> usableTrapIndices(MatchState state, PlayerSide side) {
    final chain = state.chain;
    if (chain == null || !state.config.allowTraps) return const [];
    if (chain.links.length >= maxChainLinks) return const [];

    final top = chain.links.last;
    final traps = state.sideOf(side).traps;
    final indices = <int>[];

    for (var i = 0; i < traps.length; i++) {
      final trap = traps[i];
      if (trap == null) continue;
      if (trap.element == ElementType.shadow) {
        if (top.owner != side) indices.add(i);
        continue;
      }
      if (side == chain.defenderSide && chain.links.length == 1) {
        indices.add(i);
      }
    }
    return indices;
  }

  /// Applies a single `MatchAction` and returns the next state + event stream.
  static EngineResult apply(
    MatchState state,
    MatchAction action, {
    List<RuleModifier> modifiers = const [],
  }) {
    if (state.isGameOver) {
      return EngineResult(nextState: state, error: 'Maç zaten sona erdi.');
    }

    final events = <MatchEvent>[];

    // If a Chain is open, only Chain actions from `chain.waitingFor` are legal.
    if (state.chain != null) {
      if (action is ChainActivateTrapAction) {
        return _handleChainActivate(state, action, modifiers, events);
      }
      if (action is ChainPassAction) {
        return _handleChainPass(state, action, modifiers, events);
      }
      return EngineResult(
        nextState: state,
        error: 'Açık zincir varken sadece tuzak açılabilir veya pas geçilebilir.',
      );
    }

    if (action.side != state.activeSide) {
      return EngineResult(nextState: state, error: 'Sıra bu oyuncuda değil.');
    }

    return switch (action) {
      SummonAction a => _handleSummon(state, a, events),
      SetTrapAction a => _handleSetTrap(state, a, events),
      FuseAction a => _handleFuse(state, a, events),
      AttackAction a => _handleAttack(state, a, modifiers, events),
      EndTurnAction a => _handleEndTurn(state, a, modifiers, events),
      ChainActivateTrapAction() || ChainPassAction() => EngineResult(
        nextState: state,
        error: 'Şu anda açık bir zincir yok.',
      ),
    };
  }

  static EngineResult _handleSummon(
    MatchState state,
    SummonAction action,
    List<MatchEvent> events,
  ) {
    if (state.apRemaining <= 0) {
      return EngineResult(nextState: state, error: 'Hamle (AP) kalmadı.');
    }
    if (action.lane < 0 || action.lane > 2) {
      return EngineResult(nextState: state, error: 'Geçersiz şerit.');
    }
    final sideState = state.sideOf(action.side);
    if (action.handIndex < 0 || action.handIndex >= sideState.hand.length) {
      return EngineResult(nextState: state, error: 'Geçersiz el kartı.');
    }
    if (sideState.units[action.lane] != null) {
      return EngineResult(nextState: state, error: 'Bu şerit zaten dolu.');
    }

    final nextHand = List<ElementType>.from(sideState.hand);
    final elType = nextHand.removeAt(action.handIndex);
    final def = ElementsCatalog.of(elType);

    final unit = UnitInstance(
      uid: state.nextUid,
      name: def.name,
      icon: def.icon,
      atk: def.atk,
      hp: def.hp,
      maxHp: def.hp,
      isFusion: false,
      coreElement: elType,
    );

    final nextUnits = List<UnitInstance?>.from(sideState.units);
    nextUnits[action.lane] = unit;

    final nextState = state
        .withSide(
          action.side,
          sideState.copyWith(hand: nextHand, units: nextUnits),
        )
        .copyWith(
          apRemaining: state.apRemaining - 1,
          nextUid: state.nextUid + 1,
        );

    events.add(
      UnitSummonedEvent(side: action.side, lane: action.lane, unit: unit),
    );
    return EngineResult(nextState: nextState, events: events);
  }

  static EngineResult _handleSetTrap(
    MatchState state,
    SetTrapAction action,
    List<MatchEvent> events,
  ) {
    if (!state.config.allowTraps) {
      return EngineResult(nextState: state, error: 'Bu aşamada tuzaklar kapalı.');
    }
    if (state.apRemaining <= 0) {
      return EngineResult(nextState: state, error: 'Hamle (AP) kalmadı.');
    }
    if (action.trapSlot < 0 || action.trapSlot > 1) {
      return EngineResult(nextState: state, error: 'Geçersiz tuzak yuvası.');
    }

    final sideState = state.sideOf(action.side);
    if (action.handIndex < 0 || action.handIndex >= sideState.hand.length) {
      return EngineResult(nextState: state, error: 'Geçersiz el kartı.');
    }
    if (sideState.traps[action.trapSlot] != null) {
      return EngineResult(nextState: state, error: 'Bu tuzak yuvası dolu.');
    }

    final nextHand = List<ElementType>.from(sideState.hand);
    final elType = nextHand.removeAt(action.handIndex);
    final nextTraps = List<TrapInstance?>.from(sideState.traps);
    nextTraps[action.trapSlot] = TrapInstance(
      uid: state.nextUid,
      element: elType,
    );

    final nextState = state
        .withSide(
          action.side,
          sideState.copyWith(hand: nextHand, traps: nextTraps),
        )
        .copyWith(
          apRemaining: state.apRemaining - 1,
          nextUid: state.nextUid + 1,
        );

    events.add(TrapSetEvent(side: action.side, trapSlot: action.trapSlot));
    return EngineResult(nextState: nextState, events: events);
  }

  static EngineResult _handleFuse(
    MatchState state,
    FuseAction action,
    List<MatchEvent> events,
  ) {
    if (!state.config.allowFusion) {
      return EngineResult(nextState: state, error: 'Bu aşamada füzyon kapalı.');
    }
    if (state.apRemaining <= 0) {
      return EngineResult(nextState: state, error: 'Hamle (AP) kalmadı.');
    }
    if (action.sourceLane < 0 ||
        action.sourceLane > 2 ||
        action.targetLane < 0 ||
        action.targetLane > 2 ||
        action.sourceLane == action.targetLane) {
      return EngineResult(nextState: state, error: 'Geçersiz füzyon şeritleri.');
    }

    final sideState = state.sideOf(action.side);
    final uA = sideState.units[action.sourceLane];
    final uB = sideState.units[action.targetLane];
    if (uA == null || uB == null || uA.isFusion || uB.isFusion) {
      return EngineResult(
        nextState: state,
        error: 'Sadece iki temel birim birleştirilebilir.',
      );
    }

    final fusionDef = FusionsCatalog.lookup(uA.coreElement!, uB.coreElement!);
    if (fusionDef == null) {
      return EngineResult(nextState: state, error: 'Füzyon tarifi bulunamadı.');
    }

    final fused = UnitInstance(
      uid: state.nextUid,
      name: fusionDef.name,
      icon: fusionDef.icon,
      atk: fusionDef.atk,
      hp: fusionDef.hp,
      maxHp: fusionDef.hp,
      isFusion: true,
      fusionKey: fusionDef.key,
      ability: fusionDef.ability,
    );

    final nextUnits = List<UnitInstance?>.from(sideState.units);
    nextUnits[action.sourceLane] = null;
    nextUnits[action.targetLane] = fused;

    var nextState = state
        .withSide(action.side, sideState.copyWith(units: nextUnits))
        .copyWith(
          apRemaining: state.apRemaining - 1,
          nextUid: state.nextUid + 1,
        );

    events.add(
      FusionCompletedEvent(
        side: action.side,
        sourceLane: action.sourceLane,
        targetLane: action.targetLane,
        fusion: fused,
      ),
    );

    // On-Fusion-Enter (ETB) abilities
    final opp = action.side.opponent;
    switch (fused.ability) {
      case FusionAbility.etbBurn2:
        nextState = _adjustLp(nextState, opp, -2, events);
      case FusionAbility.etbBurn3:
        nextState = _adjustLp(nextState, opp, -3, events);
      case FusionAbility.etbHeal2:
        nextState = _adjustLp(nextState, action.side, 2, events);
      case FusionAbility.etbHeal3:
        nextState = _adjustLp(nextState, action.side, 3, events);
      case FusionAbility.etbHeal4:
        nextState = _adjustLp(nextState, action.side, 4, events);
      case FusionAbility.etbBreakTrap:
        final oppState = nextState.sideOf(opp);
        final trapIdx = oppState.traps.indexWhere((t) => t != null);
        if (trapIdx != -1) {
          final broken = oppState.traps[trapIdx]!;
          final nextTraps = List<TrapInstance?>.from(oppState.traps);
          nextTraps[trapIdx] = null;
          nextState = nextState.withSide(opp, oppState.copyWith(traps: nextTraps));
          events.add(
            TrapBrokenEvent(side: opp, trapSlot: trapIdx, element: broken.element),
          );
        }
      case FusionAbility.etbDrawWeaken:
        nextState = _drawCard(nextState, action.side, events);
        final oppState = nextState.sideOf(opp);
        final targetLane = oppState.units.indexWhere((u) => u != null);
        if (targetLane != -1) {
          nextState = _damageUnit(nextState, opp, targetLane, 2, events);
        }
      case FusionAbility.etbDebuff2:
        final oppState = nextState.sideOf(opp);
        var bestLane = -1;
        for (var i = 0; i < 3; i++) {
          final u = oppState.units[i];
          if (u != null &&
              (bestLane == -1 || u.atk > oppState.units[bestLane]!.atk)) {
            bestLane = i;
          }
        }
        if (bestLane != -1) {
          final nextOppUnits = List<UnitInstance?>.from(oppState.units);
          final target = nextOppUnits[bestLane]!;
          nextOppUnits[bestLane] = target.copyWith(atk: max(1, target.atk - 2));
          nextState = nextState.withSide(
            opp,
            oppState.copyWith(units: nextOppUnits),
          );
        }
      default:
        break;
    }

    return EngineResult(nextState: nextState, events: events);
  }

  static EngineResult _handleAttack(
    MatchState state,
    AttackAction action,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    // Symmetric Turn 1 safety: neither side can attack on Turn 1.
    if (state.turn <= 1) {
      return EngineResult(
        nextState: state,
        error: '1. turda saldırı yapılamaz.',
      );
    }
    if (action.lane < 0 || action.lane > 2) {
      return EngineResult(nextState: state, error: 'Geçersiz şerit.');
    }

    final atkSideState = state.sideOf(action.side);
    final attacker = atkSideState.units[action.lane];
    if (attacker == null) {
      return EngineResult(nextState: state, error: 'Bu şeritte birim yok.');
    }
    if (attacker.hasAttacked) {
      return EngineResult(
        nextState: state,
        error: 'Bu birim bu tur zaten saldırdı.',
      );
    }

    final nextAtkUnits = List<UnitInstance?>.from(atkSideState.units);
    nextAtkUnits[action.lane] = attacker.copyWith(hasAttacked: true);
    var nextState = state.withSide(
      action.side,
      atkSideState.copyWith(units: nextAtkUnits),
    );

    final defenderSide = action.side.opponent;
    final defenderUnit = nextState.sideOf(defenderSide).units[action.lane];
    final directLp =
        defenderUnit == null || attacker.ability == FusionAbility.direct;

    events.add(
      AttackDeclaredEvent(
        attackerSide: action.side,
        lane: action.lane,
        directLpAttack: directLp,
      ),
    );

    final chain = ChainState(
      attackerSide: action.side,
      lane: action.lane,
      directLpAttack: directLp,
      waitingFor: defenderSide,
      consecutivePasses: 0,
      links: [ChainLink(type: ChainLinkType.attack, owner: action.side)],
    );

    nextState = nextState.copyWith(chain: chain);

    // Fast-resolve immediately when defender has no usable traps!
    if (usableTrapIndices(nextState, defenderSide).isEmpty) {
      nextState = _resolveOpenChain(nextState, modifiers, events);
    }

    return EngineResult(nextState: nextState, events: events);
  }

  static EngineResult _handleChainActivate(
    MatchState state,
    ChainActivateTrapAction action,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    final chain = state.chain!;
    if (action.side != chain.waitingFor) {
      return EngineResult(
        nextState: state,
        error: 'Zincirde tepki sırası sende değil.',
      );
    }

    final usable = usableTrapIndices(state, action.side);
    if (!usable.contains(action.trapSlot)) {
      return EngineResult(
        nextState: state,
        error: 'Bu tuzak şu anda açılamaz.',
      );
    }

    final sideState = state.sideOf(action.side);
    final trap = sideState.traps[action.trapSlot]!;
    final nextTraps = List<TrapInstance?>.from(sideState.traps);
    nextTraps[action.trapSlot] = null;

    var nextState = state.withSide(action.side, sideState.copyWith(traps: nextTraps));

    // Twilight (chainBoost): gains +2 ATK if defender activates a trap against it.
    final attacker = nextState.sideOf(chain.attackerSide).units[chain.lane];
    if (attacker != null &&
        attacker.ability == FusionAbility.chainBoost &&
        chain.links.length == 1 &&
        action.side == chain.defenderSide) {
      final atkSideState = nextState.sideOf(chain.attackerSide);
      final nextUnits = List<UnitInstance?>.from(atkSideState.units);
      nextUnits[chain.lane] = attacker.copyWith(atk: attacker.atk + 2);
      nextState = nextState.withSide(
        chain.attackerSide,
        atkSideState.copyWith(units: nextUnits),
      );
    }

    final nextLinks = List<ChainLink>.from(chain.links)
      ..add(
        ChainLink(
          type: ChainLinkType.trap,
          owner: action.side,
          element: trap.element,
        ),
      );

    events.add(
      TrapRevealedEvent(
        owner: action.side,
        trapSlot: action.trapSlot,
        element: trap.element,
        linkIndex: nextLinks.length - 1,
      ),
    );

    final nextWaiting = action.side.opponent;
    nextState = nextState.copyWith(
      chain: chain.copyWith(
        waitingFor: nextWaiting,
        consecutivePasses: 0,
        links: nextLinks,
      ),
    );

    nextState = _advanceOrResolveChain(nextState, modifiers, events);
    return EngineResult(nextState: nextState, events: events);
  }

  static EngineResult _handleChainPass(
    MatchState state,
    ChainPassAction action,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    final chain = state.chain!;
    if (action.side != chain.waitingFor) {
      return EngineResult(
        nextState: state,
        error: 'Zincirde pas sırası sende değil.',
      );
    }

    var nextState = state.copyWith(
      chain: chain.copyWith(
        waitingFor: action.side.opponent,
        consecutivePasses: chain.consecutivePasses + 1,
      ),
    );

    nextState = _advanceOrResolveChain(nextState, modifiers, events);
    return EngineResult(nextState: nextState, events: events);
  }

  /// Auto-passes sides that have no legal response traps, and triggers reverse
  /// LIFO resolution as soon as both sides pass or max chain depth is reached.
  static MatchState _advanceOrResolveChain(
    MatchState state,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    var current = state;
    while (current.chain != null) {
      final c = current.chain!;
      if (c.consecutivePasses >= 2 || c.links.length >= maxChainLinks) {
        return _resolveOpenChain(current, modifiers, events);
      }
      if (usableTrapIndices(current, c.waitingFor).isNotEmpty) {
        return current;
      }
      current = current.copyWith(
        chain: c.copyWith(
          waitingFor: c.waitingFor.opponent,
          consecutivePasses: c.consecutivePasses + 1,
        ),
      );
    }
    return current;
  }

  /// Resolves the open Chain strictly in reverse order (LIFO: last trap first).
  static MatchState _resolveOpenChain(
    MatchState state,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    final chain = state.chain!;
    var current = state;
    final links = List<ChainLink>.from(chain.links);

    var attackStopped = false;
    var zeroDamage = false;
    var halfAttack = false;

    for (var idx = links.length - 1; idx >= 0; idx--) {
      final link = links[idx];
      if (link.negated) {
        links[idx] = link.copyWith(resolved: true);
        continue;
      }

      if (link.type == ChainLinkType.trap) {
        final el = link.element!;
        final atkSide = chain.attackerSide;
        final defSide = chain.defenderSide;
        final attacker = current.sideOf(atkSide).units[chain.lane];
        final defender = chain.directLpAttack
            ? null
            : current.sideOf(defSide).units[chain.lane];

        var summary = '';
        switch (el) {
          case ElementType.shadow:
            if (idx > 0) {
              links[idx - 1] = links[idx - 1].copyWith(negated: true);
              events.add(
                ChainLinkNegatedEvent(
                  negatedLinkIndex: idx - 1,
                  byLinkIndex: idx,
                ),
              );
              summary = 'Önceki hamle iptal edildi!';
            }
          case ElementType.fire:
            if (attacker != null) {
              current = _damageUnit(current, atkSide, chain.lane, 3, events);
              if (current.sideOf(atkSide).units[chain.lane] == null) {
                attackStopped = true;
                summary = '${attacker.name} 3 hasarla yok oldu!';
              } else {
                summary = '${attacker.name} 3 hasar aldı.';
              }
            }
          case ElementType.iron:
            zeroDamage = true;
            if (defender != null) {
              final defState = current.sideOf(defSide);
              final nextDefUnits = List<UnitInstance?>.from(defState.units);
              nextDefUnits[chain.lane] = defender.copyWith(
                hp: defender.hp + 2,
                maxHp: defender.maxHp + 2,
              );
              current = current.withSide(
                defSide,
                defState.copyWith(units: nextDefUnits),
              );
              summary = 'Hasar 0 • ${defender.name} +2 HP';
            } else {
              summary = 'Hasar 0 oldu!';
            }
          case ElementType.lightning:
            attackStopped = true;
            current = _adjustLp(current, atkSide, -2, events);
            summary = 'Saldırı durdu • -2 LP';
          case ElementType.poison:
            halfAttack = true;
            if (attacker != null) {
              final atkState = current.sideOf(atkSide);
              final nextAtkUnits = List<UnitInstance?>.from(atkState.units);
              nextAtkUnits[chain.lane] = attacker.copyWith(
                atk: max(1, attacker.atk - 2),
              );
              current = current.withSide(
                atkSide,
                atkState.copyWith(units: nextAtkUnits),
              );
              summary = 'Hasar ÷2 • ${attacker.name} -2 ATK';
            }
          case ElementType.light:
            attackStopped = true;
            final reflected = attacker?.atk ?? 0;
            if (reflected > 0) {
              current = _adjustLp(current, atkSide, -reflected, events);
            }
            summary = '$reflected hasar geri yansıdı!';
        }

        links[idx] = link.copyWith(resolved: true);
        events.add(
          TrapResolvedEvent(
            owner: link.owner,
            element: el,
            linkIndex: idx,
            summary: summary,
          ),
        );
        if (current.isGameOver) break;
      } else {
        if (!attackStopped) {
          current = _resolveCombatDamage(
            current,
            chain,
            zeroDamage: zeroDamage,
            halfAttack: halfAttack,
            modifiers: modifiers,
            events: events,
          );
        }
        links[idx] = link.copyWith(resolved: true);
      }
    }

    return current.copyWith(clearChain: true);
  }

  static MatchState _resolveCombatDamage(
    MatchState state,
    ChainState chain, {
    required bool zeroDamage,
    required bool halfAttack,
    required List<RuleModifier> modifiers,
    required List<MatchEvent> events,
  }) {
    var current = state;
    final atkSide = chain.attackerSide;
    final defSide = chain.defenderSide;
    final attacker = current.sideOf(atkSide).units[chain.lane];
    if (attacker == null) return current;

    var dmg = attacker.atk;
    for (final mod in modifiers) {
      dmg = mod.modifyAttackDamage(atkSide, attacker, dmg);
    }
    if (halfAttack) dmg = dmg ~/ 2;
    if (zeroDamage) dmg = 0;

    final defender = chain.directLpAttack
        ? null
        : current.sideOf(defSide).units[chain.lane];

    // Direct LP hit (empty opposing lane or `direct` ability)
    if (defender == null) {
      if (dmg > 0) {
        current = _adjustLp(current, defSide, -dmg, events);
        if (attacker.ability == FusionAbility.pierceHeal) {
          current = _adjustLp(current, atkSide, 1, events);
        }
      }
      return current;
    }

    // Opposing unit clash
    var defHp = defender.hp;
    var defCounter = defender.atk;

    if (attacker.ability == FusionAbility.firstStrike2 && dmg > 0) {
      defHp -= 2;
      if (defHp <= 0) defCounter = 0;
    }

    defHp -= dmg;
    if (dmg > 0) {
      events.add(UnitDamagedEvent(side: defSide, lane: chain.lane, damage: dmg));
    }

    var overflow = 0;
    if ((attacker.ability == FusionAbility.pierce ||
            attacker.ability == FusionAbility.pierceHeal) &&
        defHp < 0) {
      overflow = -defHp;
    }

    // Update defender state
    final defState = current.sideOf(defSide);
    final nextDefUnits = List<UnitInstance?>.from(defState.units);
    nextDefUnits[chain.lane] = defender.copyWith(hp: defHp);
    current = current.withSide(defSide, defState.copyWith(units: nextDefUnits));

    // Apply attacker damage (counter + thorns + corrode)
    var atkHp = attacker.hp - defCounter;
    var atkAtk = attacker.atk;
    if (defender.ability == FusionAbility.thorns2) atkHp -= 2;
    if (defender.ability == FusionAbility.corrode) atkAtk = max(1, atkAtk - 2);

    if (defCounter > 0) {
      events.add(
        UnitDamagedEvent(side: atkSide, lane: chain.lane, damage: defCounter),
      );
    }

    final atkState = current.sideOf(atkSide);
    final nextAtkUnits = List<UnitInstance?>.from(atkState.units);
    nextAtkUnits[chain.lane] = attacker.copyWith(atk: atkAtk, hp: atkHp);
    current = current.withSide(atkSide, atkState.copyWith(units: nextAtkUnits));

    // Process deaths / Phoenix rebirth
    if (defHp <= 0) {
      current = _destroyUnit(current, defSide, chain.lane, events);
    }
    if (atkHp <= 0) {
      current = _destroyUnit(current, atkSide, chain.lane, events);
    }

    if (overflow > 0) {
      current = _adjustLp(current, defSide, -overflow, events);
    }
    if (attacker.ability == FusionAbility.pierceHeal && dmg > 0) {
      current = _adjustLp(current, atkSide, 1, events);
    }

    return current;
  }

  static EngineResult _handleEndTurn(
    MatchState state,
    EndTurnAction action,
    List<RuleModifier> modifiers,
    List<MatchEvent> events,
  ) {
    var current = _applyEndOfTurnAbilities(state, action.side, events);
    if (current.isGameOver) {
      return EngineResult(nextState: current, events: events);
    }

    final nextSide = action.side.opponent;
    final nextTurn =
        nextSide == PlayerSide.player ? current.turn + 1 : current.turn;

    var nextAp = current.config.apPerTurn;
    for (final mod in modifiers) {
      nextAp = mod.modifyTurnAp(nextSide, nextTurn, nextAp);
    }

    // Reset `hasAttacked` for the incoming active side
    final incoming = current.sideOf(nextSide);
    final refreshedUnits = incoming.units
        .map((u) => u?.copyWith(hasAttacked: false))
        .toList();

    current = current
        .withSide(nextSide, incoming.copyWith(units: refreshedUnits))
        .copyWith(
          turn: nextTurn,
          activeSide: nextSide,
          apRemaining: nextAp,
        );

    current = _drawCard(current, nextSide, events);
    events.add(TurnChangedEvent(turn: nextTurn, activeSide: nextSide));

    return EngineResult(nextState: current, events: events);
  }

  static MatchState _applyEndOfTurnAbilities(
    MatchState state,
    PlayerSide side,
    List<MatchEvent> events,
  ) {
    var current = state;
    final opp = side.opponent;
    final units = List<UnitInstance?>.from(current.sideOf(side).units);

    for (final u in units) {
      if (u == null) continue;
      if (u.ability == FusionAbility.eotAoE1) {
        for (var lane = 0; lane < 3; lane++) {
          if (current.sideOf(opp).units[lane] != null) {
            current = _damageUnit(current, opp, lane, 1, events);
          }
        }
      } else if (u.ability == FusionAbility.eotHeal2) {
        current = _adjustLp(current, side, 2, events);
      }
    }
    return current;
  }

  static MatchState _damageUnit(
    MatchState state,
    PlayerSide side,
    int lane,
    int dmg,
    List<MatchEvent> events,
  ) {
    final s = state.sideOf(side);
    final unit = s.units[lane];
    if (unit == null) return state;

    final newHp = unit.hp - dmg;
    final nextUnits = List<UnitInstance?>.from(s.units);
    nextUnits[lane] = unit.copyWith(hp: newHp);
    var current = state.withSide(side, s.copyWith(units: nextUnits));

    events.add(UnitDamagedEvent(side: side, lane: lane, damage: dmg));
    if (newHp <= 0) {
      current = _destroyUnit(current, side, lane, events);
    }
    return current;
  }

  static MatchState _destroyUnit(
    MatchState state,
    PlayerSide side,
    int lane,
    List<MatchEvent> events,
  ) {
    final s = state.sideOf(side);
    final unit = s.units[lane];
    if (unit == null) return state;

    final nextUnits = List<UnitInstance?>.from(s.units);
    if (unit.ability == FusionAbility.rebirth && !unit.rebirthUsed) {
      nextUnits[lane] = unit.copyWith(
        atk: 3,
        hp: 3,
        maxHp: 3,
        rebirthUsed: true,
      );
      events.add(UnitRebornEvent(side: side, lane: lane, unitName: unit.name));
    } else {
      nextUnits[lane] = null;
      events.add(
        UnitDestroyedEvent(side: side, lane: lane, unitName: unit.name),
      );
    }
    return state.withSide(side, s.copyWith(units: nextUnits));
  }

  static MatchState _adjustLp(
    MatchState state,
    PlayerSide side,
    int delta,
    List<MatchEvent> events,
  ) {
    if (delta == 0 || state.isGameOver) return state;
    final s = state.sideOf(side);
    final nextLp = (s.lp + delta).clamp(0, state.config.maxLpCap);
    var current = state.withSide(side, s.copyWith(lp: nextLp));
    events.add(LpChangedEvent(side: side, delta: delta, newLp: nextLp));

    if (current.player.lp <= 0 || current.enemy.lp <= 0) {
      final winner = current.enemy.lp <= 0 && current.player.lp > 0
          ? MatchWinner.player
          : (current.player.lp <= 0 && current.enemy.lp > 0
                ? MatchWinner.enemy
                : MatchWinner.draw);
      current = current.copyWith(winner: winner);
      events.add(MatchEndedEvent(winner: winner));
    }
    return current;
  }

  static MatchState _drawCard(
    MatchState state,
    PlayerSide side,
    List<MatchEvent> events,
  ) {
    final s = state.sideOf(side);
    if (s.hand.length >= state.config.maxHandSize) return state;

    final nextDeck = List<ElementType>.from(s.deck);
    if (nextDeck.isEmpty) {
      nextDeck.addAll(ElementsCatalog.buildStarterDeck());
    }
    final drawn = nextDeck.removeLast();
    final nextHand = List<ElementType>.from(s.hand)..add(drawn);

    events.add(CardDrawnEvent(side: side, element: drawn));
    return state.withSide(side, s.copyWith(deck: nextDeck, hand: nextHand));
  }
}
