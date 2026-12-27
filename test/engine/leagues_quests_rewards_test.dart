import 'package:chain_fusion/core/data/leagues_catalog.dart';
import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:chain_fusion/core/engine/models/player_progress.dart';
import 'package:chain_fusion/core/engine/models/player_stats.dart';
import 'package:chain_fusion/core/engine/models/quests_and_rewards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('7-Tier League & ELO System', () {
    test('maps ELO across all 7 alchemy tiers and computes progress', () {
      expect(LeagueSystem.tiers.length, 7);
      expect(LeagueSystem.tierForElo(750).id, LeagueTierId.wood);
      expect(LeagueSystem.tierForElo(1000).id, LeagueTierId.bronze);
      expect(LeagueSystem.tierForElo(1150).id, LeagueTierId.silver);
      expect(LeagueSystem.tierForElo(1350).id, LeagueTierId.gold);
      expect(LeagueSystem.tierForElo(1600).id, LeagueTierId.platinum);
      expect(LeagueSystem.tierForElo(1800).id, LeagueTierId.obsidian);
      expect(LeagueSystem.tierForElo(2100).id, LeagueTierId.emperor);
      expect(LeagueSystem.nextTierForElo(2100), isNull);
      expect(LeagueSystem.progressToNextTier(1000), closeTo(0.5, 0.01));
    });

    test('calculates ELO delta with streak bonus and floor protection', () {
      expect(
        LeagueSystem.calculateEloDelta(
          playerElo: 1000,
          winner: MatchWinner.player,
          mode: MatchMode.onboarding,
        ),
        0,
      );

      final normalWin = LeagueSystem.calculateEloDelta(
        playerElo: 1000,
        winner: MatchWinner.player,
        mode: MatchMode.pvpRanked,
        currentWinStreak: 0,
      );
      final streakWin = LeagueSystem.calculateEloDelta(
        playerElo: 1000,
        winner: MatchWinner.player,
        mode: MatchMode.pvpRanked,
        currentWinStreak: 3,
      );
      expect(normalWin, greaterThan(0));
      expect(streakWin, normalWin + 4);
      expect(LeagueSystem.applyEloDelta(605, -20), LeagueSystem.minEloFloor);
    });
  });

  group('Daily Quests, 7-Day Check-In & Milestones', () {
    test('completes all 3 daily quests, claims them, and opens 3/3 Bonus Chest', () {
      var p = PlayerProgress.initial(
        guestId: 'guest_5555',
        dateKey: '2026-12-27',
      );
      expect(p.dailyQuests.quests.length, 3);

      // Play enough matches with fusions, traps, direct damage, and puzzle solve
      for (var i = 0; i < 3; i++) {
        p = p.withRecordedMatch(
          MatchRecord(
            id: 'm_$i',
            mode: i == 0 ? MatchMode.dailyPuzzle : MatchMode.pvpRanked,
            opponentName: 'Rakip $i',
            winner: MatchWinner.player,
            turnsPlayed: 4,
            remainingLp: 14,
            fusionsPerformed: 2,
            trapsActivated: 1,
            playedAtIso: '2026-12-27T10:00:00Z',
          ),
          directDamageDealt: 10,
          todayKey: '2026-12-27',
        );
      }

      expect(p.dailyQuests.allCompleted, isTrue);
      expect(p.dailyQuests.isBonusChestClaimable, isTrue);

      for (final q in p.dailyQuests.quests) {
        final claimed = p.tryClaimDailyQuest(q.id);
        expect(claimed, isNotNull);
        p = claimed!;
      }

      final goldBeforeChest = p.gold;
      final afterChest = p.tryClaimDailyBonusChest();
      expect(afterChest, isNotNull);
      expect(afterChest!.gold, goldBeforeChest + DailyQuestState.bonusChestGold);
      expect(afterChest.tryClaimDailyBonusChest(), isNull); // cannot double-claim
    });

    test('7-day check-in rewards once per day and advances streak on next day', () {
      var p = PlayerProgress.initial(dateKey: '2026-12-27');
      expect(p.loginStreak.canClaimToday('2026-12-27'), isTrue);

      p = p.tryClaimDailyCheckIn('2026-12-27')!;
      expect(p.gold, 20);
      expect(p.loginStreak.streakDay, 1);
      expect(p.tryClaimDailyCheckIn('2026-12-27'), isNull); // already claimed today

      p = p.tryClaimDailyCheckIn('2026-12-28')!;
      expect(p.gold, 50); // +30 on Day 2
      expect(p.loginStreak.streakDay, 2);
    });

    test('League promotion & Codex milestones unlock and prevent double claim', () {
      var p = PlayerProgress.initial(dateKey: '2026-12-27').copyWith(
        profile: PlayerProfile.guest().copyWith(elo: 1120), // Silver League!
        discoveredFusions: const {'a', 'b', 'c', 'd', 'e'}, // 5 Fusions!
      );

      expect(p.leagueTier.id, LeagueTierId.silver);
      final afterSilver = p.tryClaimMilestone('league_silver');
      expect(afterSilver, isNotNull);
      expect(afterSilver!.gold, 75);
      expect(afterSilver.tryClaimMilestone('league_silver'), isNull);

      final afterCodex = afterSilver.tryClaimMilestone('codex_5');
      expect(afterCodex, isNotNull);
      expect(afterCodex!.gold, 125);
    });
  });
}
