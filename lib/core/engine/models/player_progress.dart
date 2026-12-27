import '../../data/elements_catalog.dart';
import '../../data/leagues_catalog.dart';
import 'element_type.dart';
import 'player_stats.dart';
import 'quests_and_rewards.dart';

/// Persistent player progression model (profile, league/ELO, stats, daily quests,
/// 7-day check-in, milestone rewards, 12 -> 16 -> 20 card deck unlock, gold).
/// Pure Dart so it serializes cleanly to both SharedPreferences and Supabase.
class PlayerProgress {
  const PlayerProgress({
    required this.profile,
    required this.stats,
    required this.dailyQuests,
    required this.loginStreak,
    required this.claimedMilestones,
    required this.ownedCards,
    required this.activeDeck,
    required this.maxDeckSize,
    required this.gold,
    required this.tournamentsWon,
    required this.midBossDefeated,
    required this.finalBossDefeated,
    required this.discoveredFusions,
  });

  static const int minDeckSize = 12;
  static const int maxCopiesPerElement = 4;
  static const int fourthCopyPrice = 50;

  final PlayerProfile profile;
  final PlayerStats stats;
  final DailyQuestState dailyQuests;
  final LoginStreakState loginStreak;
  final Set<String> claimedMilestones;
  final Map<ElementType, int> ownedCards;
  final List<ElementType> activeDeck;
  final int maxDeckSize;
  final int gold;
  final int tournamentsWon;
  final bool midBossDefeated;
  final bool finalBossDefeated;
  final Set<String> discoveredFusions;

  factory PlayerProgress.initial({String? guestId, String? dateKey}) {
    final today = dateKey ?? DailyQuestState.dateKeyOf(DateTime.now());
    return PlayerProgress(
      profile: PlayerProfile.guest(guestId: guestId),
      stats: const PlayerStats(),
      dailyQuests: DailyQuestState.forDateKey(today),
      loginStreak: const LoginStreakState(),
      claimedMilestones: const {},
      ownedCards: const {
        ElementType.fire: 3,
        ElementType.iron: 3,
        ElementType.shadow: 3,
        ElementType.lightning: 3,
        ElementType.poison: 0,
        ElementType.light: 0,
      },
      activeDeck: ElementsCatalog.buildStarterDeck(),
      maxDeckSize: 12,
      gold: 0,
      tournamentsWon: 0,
      midBossDefeated: false,
      finalBossDefeated: false,
      discoveredFusions: const {},
    );
  }

  LeagueTierDef get leagueTier => LeagueSystem.tierForElo(profile.elo);

  int ownedCount(ElementType el) => ownedCards[el] ?? 0;

  bool isElementUnlocked(ElementType el) => ownedCount(el) > 0;

  int totalOwnedCards() =>
      ownedCards.values.fold<int>(0, (sum, count) => sum + count);

  /// Total unclaimed rewards badge count (daily check-in + quests + bonus chest + milestones).
  int totalUnclaimedRewards(String todayKey) {
    final checkIn = loginStreak.canClaimToday(todayKey) ? 1 : 0;
    final quests = dailyQuests.dateKey == todayKey
        ? dailyQuests.unclaimedCount
        : 0;
    final milestones = MilestonesCatalog.all
        .where((m) => m.isReached(this) && !claimedMilestones.contains(m.id))
        .length;
    return checkIn + quests + milestones;
  }

  /// Refreshes daily quests if the calendar date rolled over.
  PlayerProgress ensureDailyQuestsForDate(String todayKey) {
    if (dailyQuests.dateKey == todayKey) return this;
    return copyWith(dailyQuests: DailyQuestState.forDateKey(todayKey));
  }

  /// Validates a custom deck against current deck size bounds and owned copies.
  String? validateDeck(List<ElementType> candidate) {
    if (candidate.length < minDeckSize) {
      return 'Deste en az $minDeckSize kart olmalıdır.';
    }
    if (candidate.length > maxDeckSize) {
      return 'Deste en fazla $maxDeckSize kart olabilir (Boss yenerek büyüt!).';
    }
    final counts = <ElementType, int>{};
    for (final el in candidate) {
      counts[el] = (counts[el] ?? 0) + 1;
    }
    for (final entry in counts.entries) {
      final owned = ownedCount(entry.key);
      if (entry.value > owned) {
        return '${ElementsCatalog.of(entry.key).name} kartından en fazla $owned adet koyabilirsin.';
      }
      if (entry.value > maxCopiesPerElement) {
        return 'Aynı elementten en fazla $maxCopiesPerElement adet konulabilir.';
      }
    }
    return null;
  }

  /// Mid-Boss reward: unlocks Poison (3 copies) and raises deck cap to 16.
  PlayerProgress withMidBossReward({int bonusGold = 0}) {
    final nextOwned = Map<ElementType, int>.from(ownedCards);
    if ((nextOwned[ElementType.poison] ?? 0) < 3) {
      nextOwned[ElementType.poison] = 3;
    }
    return copyWith(
      ownedCards: nextOwned,
      maxDeckSize: maxDeckSize < 16 ? 16 : maxDeckSize,
      gold: gold + bonusGold,
      midBossDefeated: true,
    );
  }

  /// Final Boss reward: unlocks Light (3 copies) and raises deck cap to 20.
  PlayerProgress withFinalBossReward({int bonusGold = 0}) {
    final nextOwned = Map<ElementType, int>.from(ownedCards);
    if ((nextOwned[ElementType.light] ?? 0) < 3) {
      nextOwned[ElementType.light] = 3;
    }
    return copyWith(
      ownedCards: nextOwned,
      maxDeckSize: maxDeckSize < 20 ? 20 : maxDeckSize,
      gold: gold + bonusGold,
      finalBossDefeated: true,
      tournamentsWon: tournamentsWon + 1,
    );
  }

  /// Purchases the 4th copy of an already-unlocked element with gold.
  PlayerProgress? tryBuyFourthCopy(ElementType el) {
    final cur = ownedCount(el);
    if (cur < 3 || cur >= maxCopiesPerElement || gold < fourthCopyPrice) {
      return null;
    }
    final nextOwned = Map<ElementType, int>.from(ownedCards);
    nextOwned[el] = cur + 1;
    return copyWith(
      ownedCards: nextOwned,
      gold: gold - fourthCopyPrice,
    );
  }

  /// Records a completed match: updates stats, XP/Level, League ELO, and Daily Quests!
  PlayerProgress withRecordedMatch(
    MatchRecord record, {
    Map<String, int> fusionCounts = const {},
    int directDamageDealt = 0,
    String? todayKey,
  }) {
    final dateKey = todayKey ?? DailyQuestState.dateKeyOf(DateTime.now());
    final synced = ensureDailyQuestsForDate(dateKey);

    final gainedXp = switch (record.mode) {
      MatchMode.dailyPuzzle => record.winner.name == 'player' ? 25 : 5,
      _ => record.winner.name == 'player' ? 35 : 15,
    };
    final eloDelta = LeagueSystem.calculateEloDelta(
      playerElo: synced.profile.elo,
      winner: record.winner,
      mode: record.mode,
      currentWinStreak: synced.stats.currentWinStreak,
    );
    final nextElo = LeagueSystem.applyEloDelta(synced.profile.elo, eloDelta);

    return synced.copyWith(
      profile: synced.profile.addXp(gainedXp).copyWith(elo: nextElo),
      stats: synced.stats.recordMatch(
        record,
        fusionCounts: fusionCounts,
        directDamageDealt: directDamageDealt,
      ),
      dailyQuests: synced.dailyQuests.applyMatch(
        record,
        directDamageDealt: directDamageDealt,
      ),
    );
  }

  PlayerProgress? tryClaimDailyQuest(String questId) {
    DailyQuestItem? hit;
    for (final q in dailyQuests.quests) {
      if (q.id == questId) {
        hit = q;
        break;
      }
    }
    if (hit == null || !hit.isClaimable) return null;
    return copyWith(
      dailyQuests: dailyQuests.markQuestClaimed(questId),
      gold: gold + hit.goldReward,
      profile: profile.addXp(hit.xpReward),
    );
  }

  PlayerProgress? tryClaimDailyBonusChest() {
    if (!dailyQuests.isBonusChestClaimable) return null;
    return copyWith(
      dailyQuests: dailyQuests.markBonusChestClaimed(),
      gold: gold + DailyQuestState.bonusChestGold,
      profile: profile.addXp(DailyQuestState.bonusChestXp),
    );
  }

  PlayerProgress? tryClaimDailyCheckIn(String todayKey) {
    if (!loginStreak.canClaimToday(todayKey)) return null;
    final reward = loginStreak.nextRewardGold;
    return copyWith(
      loginStreak: loginStreak.claimToday(todayKey),
      gold: gold + reward,
      profile: profile.addXp(15),
    );
  }

  PlayerProgress? tryClaimMilestone(String milestoneId) {
    if (claimedMilestones.contains(milestoneId)) return null;
    final def = MilestonesCatalog.byId(milestoneId);
    if (def == null || !def.isReached(this)) return null;
    final nextClaimed = Set<String>.from(claimedMilestones)..add(milestoneId);
    return copyWith(
      claimedMilestones: nextClaimed,
      gold: gold + def.goldReward,
      profile: profile.addXp(def.xpReward),
    );
  }

  PlayerProgress copyWith({
    PlayerProfile? profile,
    PlayerStats? stats,
    DailyQuestState? dailyQuests,
    LoginStreakState? loginStreak,
    Set<String>? claimedMilestones,
    Map<ElementType, int>? ownedCards,
    List<ElementType>? activeDeck,
    int? maxDeckSize,
    int? gold,
    int? tournamentsWon,
    bool? midBossDefeated,
    bool? finalBossDefeated,
    Set<String>? discoveredFusions,
  }) {
    return PlayerProgress(
      profile: profile ?? this.profile,
      stats: stats ?? this.stats,
      dailyQuests: dailyQuests ?? this.dailyQuests,
      loginStreak: loginStreak ?? this.loginStreak,
      claimedMilestones:
          claimedMilestones ?? Set<String>.from(this.claimedMilestones),
      ownedCards: ownedCards ?? Map<ElementType, int>.from(this.ownedCards),
      activeDeck: activeDeck ?? List<ElementType>.from(this.activeDeck),
      maxDeckSize: maxDeckSize ?? this.maxDeckSize,
      gold: gold ?? this.gold,
      tournamentsWon: tournamentsWon ?? this.tournamentsWon,
      midBossDefeated: midBossDefeated ?? this.midBossDefeated,
      finalBossDefeated: finalBossDefeated ?? this.finalBossDefeated,
      discoveredFusions:
          discoveredFusions ?? Set<String>.from(this.discoveredFusions),
    );
  }

  Map<String, dynamic> toJson() => {
    'profile': profile.toJson(),
    'stats': stats.toJson(),
    'dailyQuests': dailyQuests.toJson(),
    'loginStreak': loginStreak.toJson(),
    'claimedMilestones': claimedMilestones.toList(),
    'ownedCards': {
      for (final e in ownedCards.entries) e.key.id: e.value,
    },
    'activeDeck': activeDeck.map((e) => e.id).toList(),
    'maxDeckSize': maxDeckSize,
    'gold': gold,
    'tournamentsWon': tournamentsWon,
    'midBossDefeated': midBossDefeated,
    'finalBossDefeated': finalBossDefeated,
    'discoveredFusions': discoveredFusions.toList(),
  };

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final base = PlayerProgress.initial();
    final rawProfile = json['profile'] as Map<String, dynamic>?;
    final rawStats = json['stats'] as Map<String, dynamic>?;
    final rawQuests = json['dailyQuests'] as Map<String, dynamic>?;
    final rawLogin = json['loginStreak'] as Map<String, dynamic>?;
    final rawMilestones = json['claimedMilestones'] as List<dynamic>?;
    final rawOwned = json['ownedCards'] as Map<String, dynamic>?;
    final owned = <ElementType, int>{
      for (final el in ElementType.values)
        el: (rawOwned?[el.id] as num?)?.toInt() ?? base.ownedCount(el),
    };
    final rawDeck = json['activeDeck'] as List<dynamic>?;
    final deck = rawDeck != null && rawDeck.isNotEmpty
        ? rawDeck.map((e) => ElementType.fromId(e as String)).toList()
        : base.activeDeck;
    final rawFusions = json['discoveredFusions'] as List<dynamic>?;

    return PlayerProgress(
      profile: rawProfile != null
          ? PlayerProfile.fromJson(rawProfile)
          : base.profile,
      stats: rawStats != null ? PlayerStats.fromJson(rawStats) : base.stats,
      dailyQuests: rawQuests != null
          ? DailyQuestState.fromJson(rawQuests)
          : base.dailyQuests,
      loginStreak: rawLogin != null
          ? LoginStreakState.fromJson(rawLogin)
          : base.loginStreak,
      claimedMilestones: rawMilestones != null
          ? rawMilestones.cast<String>().toSet()
          : const {},
      ownedCards: owned,
      activeDeck: deck,
      maxDeckSize: (json['maxDeckSize'] as num?)?.toInt() ?? base.maxDeckSize,
      gold: (json['gold'] as num?)?.toInt() ?? 0,
      tournamentsWon: (json['tournamentsWon'] as num?)?.toInt() ?? 0,
      midBossDefeated: json['midBossDefeated'] as bool? ?? false,
      finalBossDefeated: json['finalBossDefeated'] as bool? ?? false,
      discoveredFusions: rawFusions != null
          ? rawFusions.cast<String>().toSet()
          : const {},
    );
  }
}
