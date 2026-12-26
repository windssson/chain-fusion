import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/engine/models/element_type.dart';
import '../core/engine/models/player_progress.dart';

/// Persists offline player progression (12->16->20 cards, custom deck, gold,
/// discovered fusions, and boss unlocks) using `SharedPreferences`.
class PlayerProgressController extends ChangeNotifier {
  PlayerProgressController([PlayerProgress? initial])
    : _progress = initial ?? PlayerProgress.initial();

  static const String _storageKey = 'chain_fusion_progress_v1';

  PlayerProgress _progress;
  PlayerProgress get progress => _progress;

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
      // Keep safe defaults if local storage is unavailable (e.g. unit tests)
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_progress.toJson()));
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
