import 'dart:math';

import '../engine/models/match_models.dart';
import '../engine/models/player_stats.dart';

enum LeagueTierId {
  wood,
  bronze,
  silver,
  gold,
  platinum,
  obsidian,
  emperor;

  static LeagueTierId fromId(String id) => LeagueTierId.values.firstWhere(
    (t) => t.name == id,
    orElse: () => LeagueTierId.bronze,
  );
}

class LeagueTierDef {
  const LeagueTierDef({
    required this.id,
    required this.name,
    required this.icon,
    required this.minElo,
    this.maxElo,
    required this.seasonGoldReward,
    required this.promotionGoldReward,
    required this.accentHex,
  });

  final LeagueTierId id;
  final String name;
  final String icon;
  final int minElo;
  final int? maxElo;
  final int seasonGoldReward;
  final int promotionGoldReward;
  final int accentHex;
}

/// 7-Tier Dark Fantasy Alchemy League & ELO progression system (100% Pure Dart).
class LeagueSystem {
  LeagueSystem._();

  static const int startingElo = 1000;
  static const int minEloFloor = 600;
  static const int kFactor = 32;

  static const List<LeagueTierDef> tiers = [
    LeagueTierDef(
      id: LeagueTierId.wood,
      name: 'Tahta Çırak',
      icon: '🪵',
      minElo: 0,
      maxElo: 899,
      seasonGoldReward: 50,
      promotionGoldReward: 0,
      accentHex: 0xFFA1887F,
    ),
    LeagueTierDef(
      id: LeagueTierId.bronze,
      name: 'Bronz Simyacı',
      icon: '🥉',
      minElo: 900,
      maxElo: 1099,
      seasonGoldReward: 100,
      promotionGoldReward: 0,
      accentHex: 0xFFCD7F32,
    ),
    LeagueTierDef(
      id: LeagueTierId.silver,
      name: 'Gümüş Büyücü',
      icon: '🥈',
      minElo: 1100,
      maxElo: 1299,
      seasonGoldReward: 175,
      promotionGoldReward: 75,
      accentHex: 0xFFC0C8D4,
    ),
    LeagueTierDef(
      id: LeagueTierId.gold,
      name: 'Altın Kâhin',
      icon: '🥇',
      minElo: 1300,
      maxElo: 1499,
      seasonGoldReward: 250,
      promotionGoldReward: 125,
      accentHex: 0xFFF59E0B,
    ),
    LeagueTierDef(
      id: LeagueTierId.platinum,
      name: 'Platin Usta',
      icon: '💎',
      minElo: 1500,
      maxElo: 1749,
      seasonGoldReward: 400,
      promotionGoldReward: 200,
      accentHex: 0xFF38BDF8,
    ),
    LeagueTierDef(
      id: LeagueTierId.obsidian,
      name: 'Obsidyen Lord',
      icon: '🔮',
      minElo: 1750,
      maxElo: 1999,
      seasonGoldReward: 600,
      promotionGoldReward: 325,
      accentHex: 0xFFA855F7,
    ),
    LeagueTierDef(
      id: LeagueTierId.emperor,
      name: 'Simya İmparatoru',
      icon: '👑',
      minElo: 2000,
      maxElo: null,
      seasonGoldReward: 1000,
      promotionGoldReward: 500,
      accentHex: 0xFFFACC15,
    ),
  ];

  static LeagueTierDef tierForElo(int elo) {
    for (var i = tiers.length - 1; i >= 0; i--) {
      if (elo >= tiers[i].minElo) return tiers[i];
    }
    return tiers.first;
  }

  static LeagueTierDef? nextTierForElo(int elo) {
    final current = tierForElo(elo);
    final idx = tiers.indexOf(current);
    if (idx < 0 || idx >= tiers.length - 1) return null;
    return tiers[idx + 1];
  }

  /// Normalized progress [0.0..1.0] within the current League tier toward the next.
  static double progressToNextTier(int elo) {
    final cur = tierForElo(elo);
    final next = nextTierForElo(elo);
    if (next == null) return 1.0;
    final span = next.minElo - cur.minElo;
    if (span <= 0) return 1.0;
    return ((elo - cur.minElo) / span).clamp(0.0, 1.0);
  }

  /// Calculates ELO change for a finished match.
  /// - Onboarding & Daily Puzzles do not alter ELO.
  /// - Ranked / PvP / Tournament / Free Duel award K-32 ELO + 3-win streak bonus.
  static int calculateEloDelta({
    required int playerElo,
    required MatchWinner winner,
    required MatchMode mode,
    int? opponentElo,
    int currentWinStreak = 0,
  }) {
    if (mode == MatchMode.onboarding || mode == MatchMode.dailyPuzzle) {
      return 0;
    }

    final opp = opponentElo ?? playerElo;
    final expected = 1.0 / (1.0 + pow(10.0, (opp - playerElo) / 400.0));
    final score = switch (winner) {
      MatchWinner.player => 1.0,
      MatchWinner.draw => 0.5,
      MatchWinner.enemy => 0.0,
    };

    final modeWeight = switch (mode) {
      MatchMode.pvpRanked => 1.0,
      MatchMode.tournament => 0.85,
      MatchMode.pvpFriend => 0.5,
      MatchMode.freeDuel => 0.65,
      MatchMode.onboarding || MatchMode.dailyPuzzle => 0.0,
    };

    var delta = (kFactor * modeWeight * (score - expected)).round();
    if (winner == MatchWinner.player) {
      if (delta < 8) delta = 8;
      if (currentWinStreak >= 2) delta += 4; // 3+ win streak momentum bonus
    } else if (winner == MatchWinner.enemy) {
      if (delta > -6) delta = -6;
    }
    return delta;
  }

  static int applyEloDelta(int currentElo, int delta) =>
      max(minEloFloor, currentElo + delta);
}
