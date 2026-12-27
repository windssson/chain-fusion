import 'match_models.dart';

enum MatchMode {
  onboarding('Öğretici'),
  freeDuel('Serbest'),
  tournament('Turnuva'),
  dailyPuzzle('Bulmaca'),
  pvpFriend('1v1 Oda'),
  pvpRanked('1v1 Ranked');

  const MatchMode(this.label);
  final String label;

  static MatchMode fromId(String id) =>
      MatchMode.values.firstWhere(
        (m) => m.name == id,
        orElse: () => MatchMode.freeDuel,
      );
}

/// Immutable record of a single completed match for profile history & Supabase sync.
class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.mode,
    required this.opponentName,
    required this.winner,
    required this.turnsPlayed,
    required this.remainingLp,
    required this.fusionsPerformed,
    required this.trapsActivated,
    required this.playedAtIso,
  });

  final String id;
  final MatchMode mode;
  final String opponentName;
  final MatchWinner winner;
  final int turnsPlayed;
  final int remainingLp;
  final int fusionsPerformed;
  final int trapsActivated;
  final String playedAtIso;

  Map<String, dynamic> toJson() => {
    'id': id,
    'mode': mode.name,
    'opponentName': opponentName,
    'winner': winner.name,
    'turnsPlayed': turnsPlayed,
    'remainingLp': remainingLp,
    'fusionsPerformed': fusionsPerformed,
    'trapsActivated': trapsActivated,
    'playedAtIso': playedAtIso,
  };

  factory MatchRecord.fromJson(Map<String, dynamic> json) {
    final winnerRaw = json['winner'] as String? ?? 'enemy';
    final winner = MatchWinner.values.firstWhere(
      (w) => w.name == winnerRaw,
      orElse: () => MatchWinner.enemy,
    );
    return MatchRecord(
      id: json['id'] as String? ?? '',
      mode: MatchMode.fromId(json['mode'] as String? ?? 'freeDuel'),
      opponentName: json['opponentName'] as String? ?? 'Rakip',
      winner: winner,
      turnsPlayed: (json['turnsPlayed'] as num?)?.toInt() ?? 1,
      remainingLp: (json['remainingLp'] as num?)?.toInt() ?? 0,
      fusionsPerformed: (json['fusionsPerformed'] as num?)?.toInt() ?? 0,
      trapsActivated: (json['trapsActivated'] as num?)?.toInt() ?? 0,
      playedAtIso: json['playedAtIso'] as String? ?? '',
    );
  }
}

/// Pure Dart aggregated match statistics & recent history (up to 20 matches).
class PlayerStats {
  const PlayerStats({
    this.totalMatches = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.currentWinStreak = 0,
    this.bestWinStreak = 0,
    this.totalFusions = 0,
    this.totalTrapsActivated = 0,
    this.totalDirectDamage = 0,
    this.puzzlesSolved = 0,
    this.fusionUsageCounts = const {},
    this.recentMatches = const [],
  });

  static const int maxHistoryEntries = 20;

  final int totalMatches;
  final int wins;
  final int losses;
  final int draws;
  final int currentWinStreak;
  final int bestWinStreak;
  final int totalFusions;
  final int totalTrapsActivated;
  final int totalDirectDamage;
  final int puzzlesSolved;
  final Map<String, int> fusionUsageCounts;
  final List<MatchRecord> recentMatches;

  double get winRate =>
      totalMatches == 0 ? 0.0 : (wins / totalMatches) * 100.0;

  /// Returns the most frequently summoned Fusion key (e.g. `'fire+iron'`), or null.
  String? get favoriteFusionKey {
    if (fusionUsageCounts.isEmpty) return null;
    String? bestKey;
    var bestCount = -1;
    for (final entry in fusionUsageCounts.entries) {
      if (entry.value > bestCount) {
        bestCount = entry.value;
        bestKey = entry.key;
      }
    }
    return bestKey;
  }

  PlayerStats recordMatch(
    MatchRecord record, {
    Map<String, int> fusionCounts = const {},
    int directDamageDealt = 0,
  }) {
    final won = record.winner == MatchWinner.player;
    final lost = record.winner == MatchWinner.enemy;
    final draw = record.winner == MatchWinner.draw;

    final nextStreak = won ? currentWinStreak + 1 : 0;
    final nextBestStreak =
        nextStreak > bestWinStreak ? nextStreak : bestWinStreak;

    final nextFusionMap = Map<String, int>.from(fusionUsageCounts);
    for (final entry in fusionCounts.entries) {
      nextFusionMap[entry.key] = (nextFusionMap[entry.key] ?? 0) + entry.value;
    }

    final nextHistory = [record, ...recentMatches];
    if (nextHistory.length > maxHistoryEntries) {
      nextHistory.removeRange(maxHistoryEntries, nextHistory.length);
    }

    return PlayerStats(
      totalMatches: totalMatches + 1,
      wins: wins + (won ? 1 : 0),
      losses: losses + (lost ? 1 : 0),
      draws: draws + (draw ? 1 : 0),
      currentWinStreak: nextStreak,
      bestWinStreak: nextBestStreak,
      totalFusions: totalFusions + record.fusionsPerformed,
      totalTrapsActivated: totalTrapsActivated + record.trapsActivated,
      totalDirectDamage: totalDirectDamage + directDamageDealt,
      puzzlesSolved:
          puzzlesSolved + (won && record.mode == MatchMode.dailyPuzzle ? 1 : 0),
      fusionUsageCounts: nextFusionMap,
      recentMatches: nextHistory,
    );
  }

  Map<String, dynamic> toJson() => {
    'totalMatches': totalMatches,
    'wins': wins,
    'losses': losses,
    'draws': draws,
    'currentWinStreak': currentWinStreak,
    'bestWinStreak': bestWinStreak,
    'totalFusions': totalFusions,
    'totalTrapsActivated': totalTrapsActivated,
    'totalDirectDamage': totalDirectDamage,
    'puzzlesSolved': puzzlesSolved,
    'fusionUsageCounts': fusionUsageCounts,
    'recentMatches': recentMatches.map((m) => m.toJson()).toList(),
  };

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    final rawFusions = json['fusionUsageCounts'] as Map<String, dynamic>?;
    final rawHistory = json['recentMatches'] as List<dynamic>?;
    return PlayerStats(
      totalMatches: (json['totalMatches'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      draws: (json['draws'] as num?)?.toInt() ?? 0,
      currentWinStreak: (json['currentWinStreak'] as num?)?.toInt() ?? 0,
      bestWinStreak: (json['bestWinStreak'] as num?)?.toInt() ?? 0,
      totalFusions: (json['totalFusions'] as num?)?.toInt() ?? 0,
      totalTrapsActivated: (json['totalTrapsActivated'] as num?)?.toInt() ?? 0,
      totalDirectDamage: (json['totalDirectDamage'] as num?)?.toInt() ?? 0,
      puzzlesSolved: (json['puzzlesSolved'] as num?)?.toInt() ?? 0,
      fusionUsageCounts: rawFusions != null
          ? {
              for (final e in rawFusions.entries)
                e.key: (e.value as num).toInt(),
            }
          : const {},
      recentMatches: rawHistory != null
          ? rawHistory
                .map((e) => MatchRecord.fromJson(e as Map<String, dynamic>))
                .toList()
          : const [],
    );
  }
}

/// Player identity & level progression (supports Guest-first + Google linking).
class PlayerProfile {
  const PlayerProfile({
    required this.userId,
    required this.displayName,
    this.avatarIcon = '🧙',
    this.isGuest = true,
    this.googleEmail,
    this.elo = 1000,
    this.level = 1,
    this.xp = 0,
  });

  static const int xpPerLevel = 100;
  static const List<String> availableAvatars = [
    '🧙',
    '🌋',
    '🐉',
    '🥷',
    '🦅',
    '👼',
    '👁️',
    '⚔️',
  ];

  final String userId;
  final String displayName;
  final String avatarIcon;
  final bool isGuest;
  final String? googleEmail;
  final int elo;
  final int level;
  final int xp;

  double get levelProgress => (xp % xpPerLevel) / xpPerLevel;
  int get xpInCurrentLevel => xp % xpPerLevel;

  factory PlayerProfile.guest({String? guestId}) {
    final id = guestId ?? 'guest_local';
    final suffix = id.length >= 4
        ? id.substring(id.length - 4).toUpperCase()
        : '0001';
    return PlayerProfile(
      userId: id,
      displayName: 'Misafir #$suffix',
      isGuest: true,
    );
  }

  PlayerProfile addXp(int gainedXp) {
    if (gainedXp <= 0) return this;
    final nextXp = xp + gainedXp;
    final nextLevel = 1 + (nextXp ~/ xpPerLevel);
    return copyWith(xp: nextXp, level: nextLevel);
  }

  PlayerProfile copyWith({
    String? userId,
    String? displayName,
    String? avatarIcon,
    bool? isGuest,
    String? googleEmail,
    bool clearGoogleEmail = false,
    int? elo,
    int? level,
    int? xp,
  }) {
    return PlayerProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      avatarIcon: avatarIcon ?? this.avatarIcon,
      isGuest: isGuest ?? this.isGuest,
      googleEmail: clearGoogleEmail ? null : (googleEmail ?? this.googleEmail),
      elo: elo ?? this.elo,
      level: level ?? this.level,
      xp: xp ?? this.xp,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'displayName': displayName,
    'avatarIcon': avatarIcon,
    'isGuest': isGuest,
    'googleEmail': googleEmail,
    'elo': elo,
    'level': level,
    'xp': xp,
  };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) {
    return PlayerProfile(
      userId: json['userId'] as String? ?? 'guest_local',
      displayName: json['displayName'] as String? ?? 'Misafir',
      avatarIcon: json['avatarIcon'] as String? ?? '🧙',
      isGuest: json['isGuest'] as bool? ?? true,
      googleEmail: json['googleEmail'] as String?,
      elo: (json['elo'] as num?)?.toInt() ?? 1000,
      level: (json['level'] as num?)?.toInt() ?? 1,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
    );
  }
}
