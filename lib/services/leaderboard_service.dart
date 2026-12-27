import '../core/data/leagues_catalog.dart';
import '../core/engine/models/player_progress.dart';
import 'supabase_service.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.avatarIcon,
    required this.elo,
    required this.tier,
    required this.level,
    required this.wins,
    required this.losses,
    required this.isCurrentUser,
  });

  final int rank;
  final String userId;
  final String username;
  final String avatarIcon;
  final int elo;
  final LeagueTierDef tier;
  final int level;
  final int wins;
  final int losses;
  final bool isCurrentUser;
}

class LeaderboardSnapshot {
  const LeaderboardSnapshot({
    required this.entries,
    required this.isLiveCloud,
    required this.seasonTitle,
  });

  final List<LeaderboardEntry> entries;
  final bool isLiveCloud;
  final String seasonTitle;
}

/// Fetches global or league-filtered rankings from Supabase `leaderboard_view`,
/// falling back cleanly to a realistic simulated Alchemy Ladder when offline.
class LeaderboardService {
  LeaderboardService._();

  static const String defaultSeasonTitle = 'Simya Çağı — Sezon 1';

  static Future<LeaderboardSnapshot> fetch({
    required PlayerProgress currentProgress,
    bool onlyCurrentLeague = false,
  }) async {
    final client = SupabaseService.client;
    if (client != null) {
      try {
        final rows = await client
            .from('leaderboard_view')
            .select()
            .limit(50)
            .timeout(const Duration(seconds: 5));

        final currentId = currentProgress.profile.userId;
        var entries = List<Map<String, dynamic>>.from(rows).map((row) {
          final elo = (row['elo'] as num?)?.toInt() ?? 1000;
          return LeaderboardEntry(
            rank: (row['rank'] as num?)?.toInt() ?? 1,
            userId: row['id']?.toString() ?? '',
            username: row['username']?.toString() ?? 'Simyacı',
            avatarIcon: row['avatar_icon']?.toString() ?? '🧙',
            elo: elo,
            tier: LeagueSystem.tierForElo(elo),
            level: (row['level'] as num?)?.toInt() ?? 1,
            wins: (row['wins'] as num?)?.toInt() ?? 0,
            losses: (row['losses'] as num?)?.toInt() ?? 0,
            isCurrentUser: row['id']?.toString() == currentId,
          );
        }).toList();

        if (onlyCurrentLeague) {
          final myTier = currentProgress.leagueTier.id;
          entries = entries.where((e) => e.tier.id == myTier).toList();
        }
        return LeaderboardSnapshot(
          entries: entries,
          isLiveCloud: true,
          seasonTitle: defaultSeasonTitle,
        );
      } catch (_) {
        // Fall back to local simulated ladder cleanly
      }
    }

    return _buildOfflineLadder(
      currentProgress: currentProgress,
      onlyCurrentLeague: onlyCurrentLeague,
    );
  }

  static LeaderboardSnapshot _buildOfflineLadder({
    required PlayerProgress currentProgress,
    required bool onlyCurrentLeague,
  }) {
    final raw = <({
      String id,
      String name,
      String icon,
      int elo,
      int level,
      int wins,
      int losses,
      bool isMe,
    })>[
      (id: 'bot_1', name: 'Karanlık Arşivist', icon: '👑', elo: 2140, level: 24, wins: 88, losses: 19, isMe: false),
      (id: 'bot_2', name: 'Alev Kâhini', icon: '🐉', elo: 1920, level: 19, wins: 67, losses: 22, isMe: false),
      (id: 'bot_3', name: 'Obsidyen Gölge', icon: '👁️', elo: 1785, level: 17, wins: 54, losses: 24, isMe: false),
      (id: 'bot_4', name: 'Fırtına Lordu', icon: '⚡', elo: 1620, level: 14, wins: 43, losses: 21, isMe: false),
      (id: 'bot_5', name: 'Başmelek Sera', icon: '👼', elo: 1510, level: 13, wins: 39, losses: 25, isMe: false),
      (id: 'bot_6', name: 'Kül Suikastçısı', icon: '🥷', elo: 1380, level: 11, wins: 31, losses: 19, isMe: false),
      (id: 'bot_7', name: 'Veba Simyacısı', icon: '🧪', elo: 1245, level: 9, wins: 26, losses: 18, isMe: false),
      (id: 'bot_8', name: 'Demir Muhafız', icon: '🛡️', elo: 1130, level: 7, wins: 19, losses: 16, isMe: false),
      (id: 'bot_9', name: 'Kızıl Çırak', icon: '🔥', elo: 1045, level: 5, wins: 12, losses: 11, isMe: false),
      (id: 'bot_10', name: 'Gölge İzci', icon: '🌑', elo: 965, level: 4, wins: 8, losses: 10, isMe: false),
      (id: 'bot_11', name: 'Lav Bekçisi', icon: '🌋', elo: 915, level: 3, wins: 6, losses: 9, isMe: false),
      (id: 'bot_12', name: 'Tahta Acemi', icon: '🪵', elo: 830, level: 2, wins: 3, losses: 8, isMe: false),
      (
        id: currentProgress.profile.userId,
        name: currentProgress.profile.displayName,
        icon: currentProgress.profile.avatarIcon,
        elo: currentProgress.profile.elo,
        level: currentProgress.profile.level,
        wins: currentProgress.stats.wins,
        losses: currentProgress.stats.losses,
        isMe: true,
      ),
    ];

    raw.sort((a, b) => b.elo.compareTo(a.elo));

    var entries = <LeaderboardEntry>[
      for (var i = 0; i < raw.length; i++)
        LeaderboardEntry(
          rank: i + 1,
          userId: raw[i].id,
          username: raw[i].name,
          avatarIcon: raw[i].icon,
          elo: raw[i].elo,
          tier: LeagueSystem.tierForElo(raw[i].elo),
          level: raw[i].level,
          wins: raw[i].wins,
          losses: raw[i].losses,
          isCurrentUser: raw[i].isMe,
        ),
    ];

    if (onlyCurrentLeague) {
      final myTier = currentProgress.leagueTier.id;
      entries = entries.where((e) => e.tier.id == myTier).toList();
    }

    return LeaderboardSnapshot(
      entries: entries,
      isLiveCloud: false,
      seasonTitle: defaultSeasonTitle,
    );
  }
}
