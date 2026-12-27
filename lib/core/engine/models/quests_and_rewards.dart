import 'dart:math';

import '../../data/leagues_catalog.dart';
import 'match_models.dart';
import 'player_progress.dart';
import 'player_stats.dart';

enum DailyQuestKind {
  winMatches,
  performFusions,
  activateTraps,
  playMatches,
  solvePuzzle,
  dealDirectDamage;

  static DailyQuestKind fromId(String id) => DailyQuestKind.values.firstWhere(
    (k) => k.name == id,
    orElse: () => DailyQuestKind.playMatches,
  );
}

class DailyQuestItem {
  const DailyQuestItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.icon,
    required this.target,
    this.progress = 0,
    required this.goldReward,
    required this.xpReward,
    this.claimed = false,
  });

  final String id;
  final DailyQuestKind kind;
  final String title;
  final String icon;
  final int target;
  final int progress;
  final int goldReward;
  final int xpReward;
  final bool claimed;

  bool get isCompleted => progress >= target;
  bool get isClaimable => isCompleted && !claimed;
  double get ratio => target <= 0 ? 1.0 : (progress / target).clamp(0.0, 1.0);

  DailyQuestItem copyWith({int? progress, bool? claimed}) {
    return DailyQuestItem(
      id: id,
      kind: kind,
      title: title,
      icon: icon,
      target: target,
      progress: progress ?? this.progress,
      goldReward: goldReward,
      xpReward: xpReward,
      claimed: claimed ?? this.claimed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'icon': icon,
    'target': target,
    'progress': progress,
    'goldReward': goldReward,
    'xpReward': xpReward,
    'claimed': claimed,
  };

  factory DailyQuestItem.fromJson(Map<String, dynamic> json) {
    return DailyQuestItem(
      id: json['id'] as String? ?? '',
      kind: DailyQuestKind.fromId(json['kind'] as String? ?? 'playMatches'),
      title: json['title'] as String? ?? 'Görev',
      icon: json['icon'] as String? ?? '⚔️',
      target: (json['target'] as num?)?.toInt() ?? 1,
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      goldReward: (json['goldReward'] as num?)?.toInt() ?? 30,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 20,
      claimed: json['claimed'] as bool? ?? false,
    );
  }
}

/// Manages the 3 rotating Daily Quests + Daily 3/3 Alchemy Bonus Chest.
class DailyQuestState {
  const DailyQuestState({
    required this.dateKey,
    required this.quests,
    this.bonusChestClaimed = false,
  });

  static const int bonusChestGold = 80;
  static const int bonusChestXp = 50;

  final String dateKey; // YYYY-MM-DD
  final List<DailyQuestItem> quests;
  final bool bonusChestClaimed;

  int get completedCount => quests.where((q) => q.isCompleted).length;
  bool get allCompleted =>
      quests.isNotEmpty && quests.every((q) => q.isCompleted);
  bool get isBonusChestClaimable => allCompleted && !bonusChestClaimed;

  int get unclaimedCount =>
      quests.where((q) => q.isClaimable).length +
      (isBonusChestClaimable ? 1 : 0);

  static String dateKeyOf(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  static const List<DailyQuestItem> _pool = [
    DailyQuestItem(
      id: 'q_win_2',
      kind: DailyQuestKind.winMatches,
      title: '2 Düello Kazan',
      icon: '🏆',
      target: 2,
      goldReward: 40,
      xpReward: 25,
    ),
    DailyQuestItem(
      id: 'q_fuse_3',
      kind: DailyQuestKind.performFusions,
      title: '3 Canlı Füzyon Yap',
      icon: '✨',
      target: 3,
      goldReward: 35,
      xpReward: 20,
    ),
    DailyQuestItem(
      id: 'q_trap_2',
      kind: DailyQuestKind.activateTraps,
      title: '2 Gizli Tuzak Aç',
      icon: '🃏',
      target: 2,
      goldReward: 30,
      xpReward: 20,
    ),
    DailyQuestItem(
      id: 'q_play_3',
      kind: DailyQuestKind.playMatches,
      title: '3 Maç Tamamla',
      icon: '⚔️',
      target: 3,
      goldReward: 30,
      xpReward: 15,
    ),
    DailyQuestItem(
      id: 'q_puzzle_1',
      kind: DailyQuestKind.solvePuzzle,
      title: '1 Günlük Bulmaca Çöz',
      icon: '🧩',
      target: 1,
      goldReward: 45,
      xpReward: 30,
    ),
    DailyQuestItem(
      id: 'q_dmg_15',
      kind: DailyQuestKind.dealDirectDamage,
      title: '15 Direkt LP Hasarı Vur',
      icon: '💥',
      target: 15,
      goldReward: 40,
      xpReward: 25,
    ),
  ];

  /// Deterministically picks 3 distinct quests for `dateKey`.
  factory DailyQuestState.forDateKey(String dateKey) {
    final seed = dateKey.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c);
    final start = seed.abs() % _pool.length;
    final picked = <DailyQuestItem>[
      for (var i = 0; i < 3; i++) _pool[(start + i * 2) % _pool.length],
    ];
    return DailyQuestState(dateKey: dateKey, quests: picked);
  }

  DailyQuestState applyMatch(
    MatchRecord record, {
    int directDamageDealt = 0,
  }) {
    final won = record.winner == MatchWinner.player;
    final updated = quests.map((q) {
      final delta = switch (q.kind) {
        DailyQuestKind.winMatches => won ? 1 : 0,
        DailyQuestKind.performFusions => record.fusionsPerformed,
        DailyQuestKind.activateTraps => record.trapsActivated,
        DailyQuestKind.playMatches => 1,
        DailyQuestKind.solvePuzzle =>
          (won && record.mode == MatchMode.dailyPuzzle) ? 1 : 0,
        DailyQuestKind.dealDirectDamage => directDamageDealt,
      };
      if (delta <= 0) return q;
      return q.copyWith(progress: min(q.target, q.progress + delta));
    }).toList();

    return DailyQuestState(
      dateKey: dateKey,
      quests: updated,
      bonusChestClaimed: bonusChestClaimed,
    );
  }

  DailyQuestState markQuestClaimed(String questId) {
    return DailyQuestState(
      dateKey: dateKey,
      quests: [
        for (final q in quests)
          q.id == questId ? q.copyWith(claimed: true) : q,
      ],
      bonusChestClaimed: bonusChestClaimed,
    );
  }

  DailyQuestState markBonusChestClaimed() {
    return DailyQuestState(
      dateKey: dateKey,
      quests: quests,
      bonusChestClaimed: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'quests': quests.map((q) => q.toJson()).toList(),
    'bonusChestClaimed': bonusChestClaimed,
  };

  factory DailyQuestState.fromJson(Map<String, dynamic> json) {
    final dateKey =
        json['dateKey'] as String? ?? DailyQuestState.dateKeyOf(DateTime.now());
    final rawQuests = json['quests'] as List<dynamic>?;
    if (rawQuests == null || rawQuests.isEmpty) {
      return DailyQuestState.forDateKey(dateKey);
    }
    return DailyQuestState(
      dateKey: dateKey,
      quests: rawQuests
          .map((e) => DailyQuestItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      bonusChestClaimed: json['bonusChestClaimed'] as bool? ?? false,
    );
  }
}

/// 7-Day Daily Check-In Login Streak Rewards.
class LoginStreakState {
  const LoginStreakState({
    this.streakDay = 0, // 0..7 claimed in current cycle
    this.lastClaimDateKey,
  });

  static const List<int> dayGoldRewards = [20, 30, 40, 50, 65, 80, 150];

  final int streakDay;
  final String? lastClaimDateKey;

  bool canClaimToday(String todayKey) => lastClaimDateKey != todayKey;

  int get nextRewardDayIndex => streakDay % dayGoldRewards.length;
  int get nextRewardGold => dayGoldRewards[nextRewardDayIndex];

  LoginStreakState claimToday(String todayKey) {
    final nextDay = (streakDay % dayGoldRewards.length) + 1;
    return LoginStreakState(streakDay: nextDay, lastClaimDateKey: todayKey);
  }

  Map<String, dynamic> toJson() => {
    'streakDay': streakDay,
    'lastClaimDateKey': lastClaimDateKey,
  };

  factory LoginStreakState.fromJson(Map<String, dynamic> json) {
    return LoginStreakState(
      streakDay: (json['streakDay'] as num?)?.toInt() ?? 0,
      lastClaimDateKey: json['lastClaimDateKey'] as String?,
    );
  }
}

/// One-time League promotion & career milestone rewards.
class MilestoneRewardDef {
  const MilestoneRewardDef({
    required this.id,
    required this.title,
    required this.desc,
    required this.icon,
    required this.goldReward,
    required this.xpReward,
    required this.isReached,
  });

  final String id;
  final String title;
  final String desc;
  final String icon;
  final int goldReward;
  final int xpReward;
  final bool Function(PlayerProgress progress) isReached;
}

class MilestonesCatalog {
  MilestonesCatalog._();

  static final List<MilestoneRewardDef> all = [
    // League Promotion Milestones
    for (final tier in LeagueSystem.tiers)
      if (tier.promotionGoldReward > 0)
        MilestoneRewardDef(
          id: 'league_${tier.id.name}',
          title: '${tier.name} Ligi',
          desc: '${tier.minElo} ELO’ya ulaş',
          icon: tier.icon,
          goldReward: tier.promotionGoldReward,
          xpReward: 40,
          isReached: (p) => p.profile.elo >= tier.minElo,
        ),
    // Fusion Codex Milestones
    MilestoneRewardDef(
      id: 'codex_5',
      title: 'Simya Kaşifi',
      desc: '5 farklı Füzyon keşfet',
      icon: '📖',
      goldReward: 50,
      xpReward: 30,
      isReached: (p) => p.discoveredFusions.length >= 5,
    ),
    MilestoneRewardDef(
      id: 'codex_12',
      title: 'Usta Simyacı',
      desc: '12 farklı Füzyon keşfet',
      icon: '🧪',
      goldReward: 120,
      xpReward: 60,
      isReached: (p) => p.discoveredFusions.length >= 12,
    ),
    MilestoneRewardDef(
      id: 'codex_21',
      title: 'Tam Füzyon Kodeksi',
      desc: '21/21 tüm Füzyonları keşfet',
      icon: '✨',
      goldReward: 300,
      xpReward: 150,
      isReached: (p) => p.discoveredFusions.length >= 21,
    ),
    // Victory Milestones
    MilestoneRewardDef(
      id: 'wins_5',
      title: 'Arena Savaşçısı',
      desc: 'Toplam 5 galibiyet kazan',
      icon: '⚔️',
      goldReward: 60,
      xpReward: 35,
      isReached: (p) => p.stats.wins >= 5,
    ),
  ];

  static MilestoneRewardDef? byId(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return null;
  }
}
