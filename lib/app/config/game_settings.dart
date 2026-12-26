/// Feature flags & match timers loaded from Supabase `game_settings`.
/// Allows enabling 1v1 Ranked PvP remotely without an app store release.
class GameSettings {
  const GameSettings({
    this.pvpRankedEnabled = false,
    this.pvpFriendEnabled = true,
    this.dailyPuzzleEnabled = true,
    this.pvpBotFallbackSec = 15,
    this.turnTimerSec = 35,
    this.chainTimerSec = 12,
    this.minAppVersion = '1.0.0',
  });

  final bool pvpRankedEnabled;
  final bool pvpFriendEnabled;
  final bool dailyPuzzleEnabled;
  final int pvpBotFallbackSec;
  final int turnTimerSec;
  final int chainTimerSec;
  final String minAppVersion;

  static const GameSettings defaults = GameSettings();

  factory GameSettings.fromKeyValueRows(List<Map<String, dynamic>> rows) {
    final map = <String, dynamic>{
      for (final row in rows)
        if (row['key'] is String) row['key'] as String: row['value'],
    };

    return GameSettings(
      pvpRankedEnabled: _asBool(map['pvp_ranked_enabled'], false),
      pvpFriendEnabled: _asBool(map['pvp_friend_enabled'], true),
      dailyPuzzleEnabled: _asBool(map['daily_puzzle_enabled'], true),
      pvpBotFallbackSec: _asInt(map['pvp_bot_fallback_sec'], 15),
      turnTimerSec: _asInt(map['turn_timer_sec'], 35),
      chainTimerSec: _asInt(map['chain_timer_sec'], 12),
      minAppVersion: _asString(map['min_app_version'], '1.0.0'),
    );
  }

  static bool _asBool(dynamic v, bool fallback) => v is bool ? v : fallback;
  static int _asInt(dynamic v, int fallback) =>
      v is num ? v.toInt() : fallback;
  static String _asString(dynamic v, String fallback) =>
      v is String ? v : fallback;
}
