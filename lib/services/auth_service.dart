import 'package:supabase_flutter/supabase_flutter.dart';

import 'progress_service.dart';
import 'supabase_service.dart';

class AuthActionResult {
  const AuthActionResult({required this.ok, required this.message});
  final bool ok;
  final String message;
}

/// Guest-first authentication & lossless Google account linking via Supabase Auth.
///
/// - New players start immediately with zero login wall (`signInAnonymously`).
/// - Linking Google upgrades the existing anonymous user via `linkIdentity` so
///   12->20 unlocked cards, gold, Fusion Codex, and match stats are preserved.
class AuthService {
  AuthService._();

  static const String _oauthRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'io.chainfusion.app://login-callback',
  );

  /// Ensures an active Guest session on app startup without blocking offline play.
  static Future<void> ensureGuestSession(
    PlayerProgressController progressController,
  ) async {
    final client = SupabaseService.client;
    if (client == null) return;

    try {
      var user = client.auth.currentUser;
      if (user == null) {
        final res = await client.auth.signInAnonymously();
        user = res.user;
      }
      if (user != null) {
        _syncAuthUserToProgress(user, progressController);
      }
    } catch (_) {
      // Offline / network error: continue seamlessly with local Guest profile.
    }
  }

  /// Links a Google account to the current Guest session (preserving progress),
  /// or signs in with Google if no anonymous session exists.
  static Future<AuthActionResult> linkGoogleAccount(
    PlayerProgressController progressController,
  ) async {
    final client = SupabaseService.client;
    if (client == null) {
      return const AuthActionResult(
        ok: false,
        message:
            'Supabase bağlı değil (Offline Mod). Google bağlama için uygulamayı SUPABASE_URL ve SUPABASE_ANON_KEY ile çalıştır.',
      );
    }

    try {
      final user = client.auth.currentUser;
      if (user != null && user.isAnonymous) {
        await client.auth.linkIdentity(
          OAuthProvider.google,
          redirectTo: _oauthRedirectUrl,
        );
      } else {
        await client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _oauthRedirectUrl,
        );
      }

      final refreshed = client.auth.currentUser;
      if (refreshed != null) {
        _syncAuthUserToProgress(refreshed, progressController);
      }

      return const AuthActionResult(
        ok: true,
        message: 'Google giriş akışı başlatıldı! Onay sonrası ilerlemen buluta yedeklenir.',
      );
    } catch (e) {
      return AuthActionResult(
        ok: false,
        message: 'Google hesabı bağlanamadı: $e',
      );
    }
  }

  /// Signs out of the linked Google account and returns to a local Guest profile.
  static Future<AuthActionResult> signOutToGuest(
    PlayerProgressController progressController,
  ) async {
    final client = SupabaseService.client;
    try {
      if (client != null) {
        await client.auth.signOut();
      }
      progressController.resetToGuestIdentity();
      return const AuthActionResult(
        ok: true,
        message: 'Google oturumu kapatıldı. Misafir moduna dönüldü.',
      );
    } catch (e) {
      return AuthActionResult(ok: false, message: 'Çıkış yapılamadı: $e');
    }
  }

  static void _syncAuthUserToProgress(
    User user,
    PlayerProgressController progressController,
  ) {
    final email = user.email;
    final isGuest = user.isAnonymous && email == null;
    progressController.applyAuthIdentity(
      userId: user.id,
      isGuest: isGuest,
      googleEmail: email,
    );
  }
}
