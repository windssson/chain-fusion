import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:chain_fusion/core/engine/models/player_progress.dart';
import 'package:chain_fusion/core/engine/models/player_stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlayerProfile & XP Leveling', () {
    test('guest profile starts at Level 1 and levels up every 100 XP', () {
      var profile = PlayerProfile.guest(guestId: 'guest_9876');
      expect(profile.isGuest, isTrue);
      expect(profile.displayName, 'Misafir #9876');
      expect(profile.level, 1);

      profile = profile.addXp(95);
      expect(profile.level, 1);
      expect(profile.xpInCurrentLevel, 95);

      profile = profile.addXp(30); // total 125 XP -> Level 2, 25/100
      expect(profile.level, 2);
      expect(profile.xpInCurrentLevel, 25);
    });
  });

  group('PlayerStats & MatchRecord Telemetry', () {
    test('tracks wins, win rate, streaks, favorite fusion, and history cap', () {
      var progress = PlayerProgress.initial(guestId: 'guest_1111');

      // Win #1 with 2 Lav Golemi fusions
      progress = progress.withRecordedMatch(
        const MatchRecord(
          id: 'm1',
          mode: MatchMode.tournament,
          opponentName: 'Kül Gözcüsü',
          winner: MatchWinner.player,
          turnsPlayed: 5,
          remainingLp: 14,
          fusionsPerformed: 2,
          trapsActivated: 1,
          playedAtIso: '2026-12-26T20:00:00Z',
        ),
        fusionCounts: const {'fire+iron': 2},
        directDamageDealt: 14,
      );

      // Win #2 (Daily Puzzle)
      progress = progress.withRecordedMatch(
        const MatchRecord(
          id: 'm2',
          mode: MatchMode.dailyPuzzle,
          opponentName: '1. Plazma Darbesi',
          winner: MatchWinner.player,
          turnsPlayed: 2,
          remainingLp: 10,
          fusionsPerformed: 1,
          trapsActivated: 0,
          playedAtIso: '2026-12-26T20:05:00Z',
        ),
        fusionCounts: const {'fire+lightning': 1},
        directDamageDealt: 10,
      );

      // Loss #1 resets current streak but keeps bestWinStreak == 2
      progress = progress.withRecordedMatch(
        const MatchRecord(
          id: 'm3',
          mode: MatchMode.freeDuel,
          opponentName: 'Simya Düellocusu',
          winner: MatchWinner.enemy,
          turnsPlayed: 7,
          remainingLp: 0,
          fusionsPerformed: 1,
          trapsActivated: 2,
          playedAtIso: '2026-12-26T20:15:00Z',
        ),
        fusionCounts: const {'fire+iron': 1},
        directDamageDealt: 6,
      );

      final st = progress.stats;
      expect(st.totalMatches, 3);
      expect(st.wins, 2);
      expect(st.losses, 1);
      expect(st.winRate, closeTo(66.67, 0.1));
      expect(st.currentWinStreak, 0);
      expect(st.bestWinStreak, 2);
      expect(st.totalFusions, 4);
      expect(st.totalTrapsActivated, 3);
      expect(st.totalDirectDamage, 30);
      expect(st.puzzlesSolved, 1);
      expect(st.favoriteFusionKey, 'fire+iron'); // 3 vs 1
      expect(st.recentMatches.first.id, 'm3');

      // XP gained: 35 + 25 + 15 = 75 XP
      expect(progress.profile.xp, 75);

      // Round-trip JSON serialization
      final restored = PlayerProgress.fromJson(progress.toJson());
      expect(restored.stats.totalMatches, 3);
      expect(restored.stats.favoriteFusionKey, 'fire+iron');
      expect(restored.profile.xp, 75);
    });

    test('loads legacy Week 3 JSON without profile/stats cleanly', () {
      final legacy = PlayerProgress.fromJson({
        'ownedCards': {'fire': 3, 'iron': 3, 'shadow': 3, 'lightning': 3},
        'activeDeck': [
          'fire', 'fire', 'fire',
          'iron', 'iron', 'iron',
          'shadow', 'shadow', 'shadow',
          'lightning', 'lightning', 'lightning',
        ],
        'maxDeckSize': 12,
        'gold': 40,
      });
      expect(legacy.gold, 40);
      expect(legacy.profile.isGuest, isTrue);
      expect(legacy.stats.totalMatches, 0);
    });
  });
}
