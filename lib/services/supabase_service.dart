import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/config/game_settings.dart';

/// Manages Supabase initialization, feature flags (`game_settings`), and
/// future 1v1 PvP Realtime + Edge Function calls.
///
/// Pass credentials at build/run time:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
class SupabaseService {
  SupabaseService._();

  static const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool _initialized = false;
  static bool get isConfigured =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;
  static bool get isReady => _initialized;

  static SupabaseClient? get client =>
      _initialized ? Supabase.instance.client : null;

  static Future<void> initialize() async {
    if (!isConfigured || _initialized) return;
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
    _initialized = true;
  }

  static Future<GameSettings> fetchGameSettings() async {
    final c = client;
    if (c == null) return GameSettings.defaults;
    try {
      final rows = await c
          .from('game_settings')
          .select('key, value')
          .timeout(const Duration(seconds: 5));
      return GameSettings.fromKeyValueRows(
        List<Map<String, dynamic>>.from(rows),
      );
    } catch (_) {
      return GameSettings.defaults;
    }
  }
}
