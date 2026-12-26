import 'package:chain_fusion/core/data/relics_catalog.dart';
import 'package:chain_fusion/core/engine/actions/match_action.dart';
import 'package:chain_fusion/core/engine/match_engine.dart';
import 'package:chain_fusion/core/engine/models/element_type.dart';
import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:chain_fusion/core/engine/models/player_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlayerProgress 12 -> 16 -> 20 Unlock Progression', () {
    test('starts with 12 starter cards (4 elements x 3) and locked Poison/Light', () {
      final p = PlayerProgress.initial();
      expect(p.maxDeckSize, 12);
      expect(p.activeDeck.length, 12);
      expect(p.ownedCount(ElementType.fire), 3);
      expect(p.ownedCount(ElementType.poison), 0);
      expect(p.ownedCount(ElementType.light), 0);
      expect(p.validateDeck(p.activeDeck), isNull);
    });

    test('Mid-Boss unlocks Poison (3 copies) + 16 deck cap; Final Boss unlocks Light + 20 cap', () {
      var p = PlayerProgress.initial();
      p = p.withMidBossReward(bonusGold: 60);
      expect(p.midBossDefeated, isTrue);
      expect(p.ownedCount(ElementType.poison), 3);
      expect(p.maxDeckSize, 16);
      expect(p.gold, 60);

      // Buy 4th copy of Fire with 50 gold
      final bought = p.tryBuyFourthCopy(ElementType.fire);
      expect(bought, isNotNull);
      expect(bought!.ownedCount(ElementType.fire), 4);
      expect(bought.gold, 10);

      // Final Boss unlock
      final champ = bought.withFinalBossReward(bonusGold: 120);
      expect(champ.finalBossDefeated, isTrue);
      expect(champ.ownedCount(ElementType.light), 3);
      expect(champ.maxDeckSize, 20);
      expect(champ.tournamentsWon, 1);

      // Round-trip JSON serialization
      final restored = PlayerProgress.fromJson(champ.toJson());
      expect(restored.maxDeckSize, 20);
      expect(restored.ownedCount(ElementType.fire), 4);
      expect(restored.ownedCount(ElementType.poison), 3);
      expect(restored.ownedCount(ElementType.light), 3);
      expect(restored.gold, 130);
    });
  });

  group('Roguelike Relics & Tournament Catalog', () {
    test('contains 8 tournament encounters with Round 4 Mid-Boss and Round 8 Final Boss', () {
      expect(TournamentCatalog.encounters.length, 8);
      expect(TournamentCatalog.encounters[3].isMidBoss, isTrue);
      expect(TournamentCatalog.encounters[7].isFinalBoss, isTrue);
      expect(TournamentCatalog.encounters[7].bossModifier, isNotNull);
    });

    test('Relic RuleModifiers modify Turn 2 AP and attack damage inside MatchEngine', () {
      final ember = RelicsCatalog.byId('ember_core')!; // +1 attack dmg
      final haste = RelicsCatalog.byId('haste_rune')!; // +1 AP on Turn 2
      final mods = [ember, haste];

      var s = MatchEngine.createMatch(
        playerOpeningHand: [ElementType.fire],
        enemyOpeningHand: [ElementType.iron],
        seed: 10,
      );
      s = MatchEngine.apply(
        s,
        const SummonAction(PlayerSide.player, handIndex: 0, lane: 0),
        modifiers: mods,
      ).nextState;
      s = MatchEngine.apply(
        s,
        const EndTurnAction(PlayerSide.player),
        modifiers: mods,
      ).nextState;
      s = MatchEngine.apply(
        s,
        const EndTurnAction(PlayerSide.enemy),
        modifiers: mods,
      ).nextState;

      // Turn 2: Haste Rune grants 3 AP!
      expect(s.turn, 2);
      expect(s.apRemaining, 3);

      // Attack with Fire (4 ATK) + Ember Core (+1) = 5 direct LP damage!
      final atkRes = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
        modifiers: mods,
      );
      expect(atkRes.isOk, isTrue);
      expect(atkRes.nextState.enemy.lp, 15); // 20 - 5
    });
  });
}
