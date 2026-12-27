import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/engine/models/element_type.dart';
import '../core/engine/models/player_progress.dart';
import '../core/engine/models/player_stats.dart';
import 'supabase_service.dart';

/// Persists offline player progression, profile, and match stats using
/// `SharedPreferences` and performs best-effort cloud sync when Supabase is ready.
class PlayerProgressController extends ChangeNotifier {
  PlayerProgressController([PlayerProgress? initial])
    : _progress = initial ?? PlayerProgress.initial(guestId: _generateGuestId());

  static const String _storageKey = 'chain_fusion_progress_v1';

  PlayerProgress _progress;
  PlayerProgress get progress => _progress;

  static String _generateGuestId() {
    final code = 1000 + Random().nextInt(9000);
    return 'guest_$code';
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _progress = PlayerProgress.fromJson(decoded);
        notifyListeners();
      }
    } catch (_) {
      // Safe fallback when SharedPreferences is unavailable (e.g. widget tests)
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_progress.toJson()));
    } catch (_) {}
    unawaited(_syncProfileToCloud());
  }

  Future<void> _syncProfileToCloud() async {
    final client = SupabaseService.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('profiles').update({
        'username': _progress.profile.displayName,
        'avatar_icon': _progress.profile.avatarIcon,
        'is_guest': _progress.profile.isGuest,
        'google_email': _progress.profile.googleEmail,
        'elo': _progress.profile.elo,
        'level': _progress.profile.level,
        'xp': _progress.profile.xp,
        'gold': _progress.gold,
        'max_deck_size': _progress.maxDeckSize,
        'discovered_fusions': _progress.discoveredFusions.toList(),
        'stats': _progress.stats.toJson(),
      }).eq('id', user.id);
    } catch (_) {
      // Best-effort offline-tolerant cloud sync
    }
  }

  void updateProfile({String? displayName, String? avatarIcon}) {
    final trimmed = displayName?.trim();
    _progress = _progress.copyWith(
      profile: _progress.profile.copyWith(
        displayName: (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
        avatarIcon: avatarIcon,
      ),
    );
    notifyListeners();
    _save();
  }

  void applyAuthIdentity({
    required String userId,
    required bool isGuest,
    String? googleEmail,
  }) {
    _progress = _progress.copyWith(
      profile: _progress.profile.copyWith(
        userId: userId,
        isGuest: isGuest,
        googleEmail: googleEmail,
        clearGoogleEmail: googleEmail == null,
      ),
    );
    notifyListeners();
    _save();
  }

  void resetToGuestIdentity() {
    final newGuest = PlayerProfile.guest(guestId: _generateGuestId());
    _progress = _progress.copyWith(
      profile: _progress.profile.copyWith(
        userId: newGuest.userId,
        isGuest: true,
        clearGoogleEmail: true,
      ),
    );
    notifyListeners();
    _save();
  }

  void recordMatchResult(
    MatchRecord record, {
    Map<String, int> fusionCounts = const {},
    int directDamageDealt = 0,
  }) {
    _progress = _progress.withRecordedMatch(
      record,
      fusionCounts: fusionCounts,
      directDamageDealt: directDamageDealt,
    );
    notifyListeners();
    _save();
    unawaited(_uploadMatchHistoryRow(record));
  }

  Future<void> _uploadMatchHistoryRow(MatchRecord record) async {
    final client = SupabaseService.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client.from('match_history').insert({
        'user_id': user.id,
        'mode': record.mode.name,
        'opponent_name': record.opponentName,
        'result': record.winner.name,
        'turns_played': record.turnsPlayed,
        'remaining_lp': record.remainingLp,
        'fusions_performed': record.fusionsPerformed,
        'traps_activated': record.trapsActivated,
      });
    } catch (_) {}
  }

  String? saveDeck(List<ElementType> candidate) {
    final err = _progress.validateDeck(candidate);
    if (err != null) return err;
    _progress = _progress.copyWith(activeDeck: candidate);
    notifyListeners();
    _save();
    return null;
  }

  void addDiscoveredFusions(Iterable<String> keys) {
    final next = Set<String>.from(_progress.discoveredFusions)..addAll(keys);
    if (next.length == _progress.discoveredFusions.length) return;
    _progress = _progress.copyWith(discoveredFusions: next);
    notifyListeners();
    _save();
  }

  void addGold(int amount) {
    if (amount <= 0) return;
    _progress = _progress.copyWith(gold: _progress.gold + amount);
    notifyListeners();
    _save();
  }

  void claimMidBossReward({int bonusGold = 0}) {
    _progress = _progress.withMidBossReward(bonusGold: bonusGold);
    notifyListeners();
    _save();
  }

  void claimFinalBossReward({int bonusGold = 0}) {
    _progress = _progress.withFinalBossReward(bonusGold: bonusGold);
    notifyListeners();
    _save();
  }

  bool buyFourthCopy(ElementType el) {
    final updated = _progress.tryBuyFourthCopy(el);
    if (updated == null) return false;
    _progress = updated;
    notifyListeners();
    _save();
    return true;
  }
}
