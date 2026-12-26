import 'dart:math';

import 'package:chain_fusion/app/config/game_settings.dart';
import 'package:chain_fusion/core/data/elements_catalog.dart';
import 'package:chain_fusion/core/data/fusions_catalog.dart';
import 'package:chain_fusion/core/engine/actions/match_action.dart';
import 'package:chain_fusion/core/engine/duel_ai.dart';
import 'package:chain_fusion/core/engine/events/match_event.dart';
import 'package:chain_fusion/core/engine/match_engine.dart';
import 'package:chain_fusion/core/engine/models/element_type.dart';
import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Catalogs & Starter Deck', () {
    test('contains 6 core elements and 12-card starter deck (4 x 3)', () {
      expect(ElementsCatalog.all.length, 6);
      final starter = ElementsCatalog.buildStarterDeck();
      expect(starter.length, 12);
      expect(starter.where((e) => e == ElementType.fire).length, 3);
      expect(starter.where((e) => e == ElementType.iron).length, 3);
      expect(starter.where((e) => e == ElementType.shadow).length, 3);
      expect(starter.where((e) => e == ElementType.lightning).length, 3);
    });

    test('contains all 21 unique fusions and lookup is commutative', () {
      expect(FusionsCatalog.all.length, 21);
      for (final a in ElementType.values) {
        for (final b in ElementType.values) {
          final ab = FusionsCatalog.lookup(a, b);
          final ba = FusionsCatalog.lookup(b, a);
          expect(ab, isNotNull, reason: 'Missing fusion for $a + $b');
          expect(ab!.key, ba!.key);
        }
      }
    });
  });

  group('Turn 1 Fairness & 3-Lane Combat', () {
    test('neither player nor enemy can attack on Turn 1', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire, ElementType.iron],
        enemyOpeningHand: [ElementType.fire, ElementType.iron],
        seed: 1,
      );
      expect(s.player.hand.length, 2);
      expect(s.enemy.hand.length, 2);

      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;

      final pAtk = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      );
      expect(pAtk.isOk, isFalse);

      // End player turn -> Enemy Turn 1
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      expect(s.activeSide, PlayerSide.enemy);
      expect(s.turn, 1);

      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.enemy, handIndex: 0, lane: 1),
      ).nextState;

      final eAtk = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.enemy, lane: 1),
      );
      expect(eAtk.isOk, isFalse);
    });

    test('empty opposing lane deals direct LP damage on Turn 2', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire],
        enemyOpeningHand: [ElementType.iron],
        seed: 2,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;
      expect(s.turn, 2);

      final res = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      );
      expect(res.isOk, isTrue);
      expect(res.nextState.enemy.lp, 16); // 20 - 4 (Fire ATK)
      expect(res.events.whereType<LpChangedEvent>().first.delta, -4);
    });
  });

  group('Live On-Board Fusion', () {
    test('fuses two core units, vacates source lane, triggers ETB burn', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire, ElementType.lightning],
        enemyOpeningHand: [ElementType.iron],
        seed: 3,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 1),
      ).nextState;

      // Advance to Turn 2 for fresh AP
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;

      final res = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 0, targetLane: 1),
      );
      expect(res.isOk, isTrue);
      expect(res.nextState.player.units[0], isNull);
      final plasma = res.nextState.player.units[1]!;
      expect(plasma.isFusion, isTrue);
      expect(plasma.name, 'Plazma Ejderi');
      expect(plasma.atk, 8);
      expect(res.nextState.enemy.lp, 18); // ETB Burn 2!
    });

    test('Phoenix rebirths once at 3/3 on first destruction', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire, ElementType.light],
        enemyOpeningHand: [ElementType.fire, ElementType.fire],
        seed: 4,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 1),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.enemy, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.enemy, handIndex: 0, lane: 1),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;

      // Player fuses Phoenix (6/6) in lane 1
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 0, targetLane: 1),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;

      // Enemy fuses Inferno Titan (8/6) in lane 1 and attacks Phoenix!
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.enemy, sourceLane: 0, targetLane: 1),
      ).nextState;
      final res = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.enemy, lane: 1),
      );
      expect(res.isOk, isTrue);
      final reborn = res.nextState.player.units[1];
      expect(reborn, isNotNull);
      expect(reborn!.atk, 3);
      expect(reborn.hp, 3);
      expect(reborn.rebirthUsed, isTrue);
      expect(res.events.whereType<UnitRebornEvent>(), isNotEmpty);
    });
  });

  group('Single-Effect Traps & Reverse LIFO Chain', () {
    test('Light Mirror reflects attack damage to attacker LP', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire],
        enemyOpeningHand: [ElementType.light],
        seed: 5,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.enemy, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;

      // Player attacks -> Chain opens waiting for Enemy
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      expect(s.chain, isNotNull);
      expect(s.chain!.waitingFor, PlayerSide.enemy);

      // Enemy flips Light Mirror -> Player has no Shadow -> auto-resolves!
      final res = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.enemy, trapSlot: 0),
      );
      expect(res.isOk, isTrue);
      expect(res.nextState.chain, isNull);
      expect(res.nextState.player.lp, 16); // Reflected 4 dmg to Player!
      expect(res.nextState.enemy.lp, 20); // Attack stopped!
    });

    test('Player Shadow cancels Enemy Light Mirror in reverse LIFO order', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire, ElementType.shadow],
        enemyOpeningHand: [ElementType.light],
        seed: 6,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.player, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.enemy, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;

      // 1. Player attacks with Fire (4 ATK)
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      // 2. Enemy flips Light Mirror
      s = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.enemy, trapSlot: 0),
      ).nextState;
      expect(s.chain, isNotNull);
      expect(s.chain!.waitingFor, PlayerSide.player);

      // 3. Player counters with Shadow -> Enemy has no traps -> resolves LIFO!
      final res = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.player, trapSlot: 0),
      );
      expect(res.isOk, isTrue);
      expect(res.nextState.chain, isNull);
      expect(res.events.whereType<ChainLinkNegatedEvent>().length, 1);
      expect(res.nextState.player.lp, 20); // Mirror was canceled!
      expect(res.nextState.enemy.lp, 16); // Fire hit Enemy LP directly!
    });

    test('Double Shadow counter: Enemy Shadow negates Player Shadow so Mirror works!', () {
      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire, ElementType.shadow],
        enemyOpeningHand: [ElementType.light, ElementType.shadow],
        seed: 7,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.player, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.player)).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.enemy, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.enemy, handIndex: 0, trapSlot: 1),
      ).nextState;
      s = MatchEngine.apply(s, const EndTurnAction(PlayerSide.enemy)).nextState;

      // Link 0: Player Fire attacks
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      // Link 1: Enemy Light Mirror
      s = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.enemy, trapSlot: 0),
      ).nextState;
      // Link 2: Player Shadow
      s = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.player, trapSlot: 0),
      ).nextState;
      expect(s.chain!.waitingFor, PlayerSide.enemy);

      // Link 3: Enemy Shadow negates Link 2 -> Link 1 (Mirror) survives and reflects 4 LP!
      final res = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.enemy, trapSlot: 1),
      );
      expect(res.isOk, isTrue);
      expect(res.nextState.chain, isNull);
      expect(res.nextState.player.lp, 16);
      expect(res.nextState.enemy.lp, 20);
    });
  });

  group('DuelAi Simulation & Remote GameSettings', () {
    test('AI vs AI completes full matches across easy, normal, hard cleanly', () {
      for (final diff in AiDifficulty.values) {
        var s = MatchEngine.createMatch(seed: 100 + diff.index);
        final rng = Random(200 + diff.index);
        var steps = 0;

        while (!s.isGameOver && steps < 400) {
          final actor = s.chain?.waitingFor ?? s.activeSide;
          final action = DuelAi.nextAction(
            s,
            side: actor,
            difficulty: diff,
            random: rng,
          );
          final res = MatchEngine.apply(s, action);
          expect(res.isOk, isTrue, reason: 'Invalid AI action: ${res.error}');
          s = res.nextState;
          steps++;
        }

        expect(
          s.isGameOver,
          isTrue,
          reason: 'Match ($diff) did not finish within 400 actions',
        );
      }
    });

    test('GameSettings parses Supabase key/value rows properly', () {
      final settings = GameSettings.fromKeyValueRows([
        {'key': 'pvp_ranked_enabled', 'value': true},
        {'key': 'turn_timer_sec', 'value': 30},
        {'key': 'min_app_version', 'value': '1.2.0'},
      ]);
      expect(settings.pvpRankedEnabled, isTrue);
      expect(settings.turnTimerSec, 30);
      expect(settings.minAppVersion, '1.2.0');
      expect(settings.pvpFriendEnabled, isTrue); // default preserved
    });
  });
}
