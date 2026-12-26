import 'package:chain_fusion/core/data/daily_puzzles_catalog.dart';
import 'package:chain_fusion/core/engine/actions/match_action.dart';
import 'package:chain_fusion/core/engine/match_engine.dart';
import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Daily 1-Turn Lethal Puzzles (All 5 verified solvable in 1 turn)', () {
    test('Puzzle 1: Plazma Darbesi (Fire+Lightning ETB 2 + 8 ATK = 10 LP)', () {
      var s = DailyPuzzlesCatalog.all[0].buildState();
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 1, targetLane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      expect(s.winner, MatchWinner.player);
    });

    test('Puzzle 2: Gölge Ters Köşesi (Set Shadow -> Attack -> Counter Mirror = 4 LP)', () {
      var s = DailyPuzzlesCatalog.all[1].buildState();
      s = MatchEngine.apply(
        s,
        const SetTrapAction(PlayerSide.player, handIndex: 0, trapSlot: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      // Enemy opens Light Mirror
      s = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.enemy, trapSlot: 0),
      ).nextState;
      // Player negates Mirror with Shadow!
      s = MatchEngine.apply(
        s,
        const ChainActivateTrapAction(PlayerSide.player, trapSlot: 0),
      ).nextState;
      expect(s.winner, MatchWinner.player);
    });

    test('Puzzle 3: Kül Delicisi (Fire+Shadow Pierce 7 vs Iron 5 = 2 overflow LP)', () {
      var s = DailyPuzzlesCatalog.all[2].buildState();
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 1, targetLane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      expect(s.winner, MatchWinner.player);
    });

    test('Puzzle 4: Duvarı Aşan Şimşek (Lightning+Shadow Direct 6 LP past 3 blockers)', () {
      var s = DailyPuzzlesCatalog.all[3].buildState();
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 1, targetLane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      expect(s.winner, MatchWinner.player);
    });

    test('Puzzle 5: Gök Gürültüsü (Mega Lightning ETB 3 + 8 ATK = 11 LP)', () {
      var s = DailyPuzzlesCatalog.all[4].buildState();
      s = MatchEngine.apply(
        s,
        const FuseAction(PlayerSide.player, sourceLane: 1, targetLane: 0),
      ).nextState;
      s = MatchEngine.apply(
        s,
        const AttackAction(PlayerSide.player, lane: 0),
      ).nextState;
      expect(s.winner, MatchWinner.player);
    });

    test('forDate deterministically rotates across all 5 puzzles', () {
      final ids = {
        for (var day = 1; day <= 5; day++)
          DailyPuzzlesCatalog.forDate(DateTime(2026, 12, day)).id,
      };
      expect(ids.length, 5);
    });
  });
}
