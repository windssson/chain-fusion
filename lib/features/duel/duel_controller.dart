import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/elements_catalog.dart';
import '../../core/engine/actions/match_action.dart';
import '../../core/engine/duel_ai.dart';
import '../../core/engine/events/match_event.dart';
import '../../core/engine/match_engine.dart';
import '../../core/engine/models/element_type.dart';
import '../../core/engine/models/match_models.dart';
import '../../core/engine/models/player_stats.dart';
import '../../core/engine/modifiers/rule_modifier.dart';
import '../../vfx/arena_vfx_game.dart';
import '../../vfx/slot_anchor_registry.dart';

typedef MatchRecordedCallback = void Function(
  MatchRecord record, {
  Map<String, int> fusionCounts,
  int directDamageDealt,
});

enum SelectionKind { hand, unit }

class DuelSelection {
  const DuelSelection({required this.kind, required this.index});
  final SelectionKind kind;
  final int index;
}

class StageMeta {
  const StageMeta({
    required this.stage,
    required this.badge,
    required this.enemyName,
    required this.tipTitle,
    required this.tipBody,
    required this.config,
  });

  final int stage;
  final String badge;
  final String enemyName;
  final String tipTitle;
  final String tipBody;
  final MatchConfig config;
}

/// Manages Duel state transitions, 3-Mini-Match onboarding, custom decks,
/// Roguelike Tournament RuleModifiers, paced AI turns, telemetry, and Flame VFX.
class DuelController extends ChangeNotifier {
  DuelController({
    int initialStage = 1,
    AiDifficulty initialDifficulty = AiDifficulty.easy,
    this.vfxGame,
    this.anchors,
    this.aiStepDelay = const Duration(milliseconds: 420),
    int? seed,
    Set<String>? sharedDiscoveredFusions,
    this.customPlayerDeck,
    this.customEnemyDeck,
    this.customConfig,
    this.customInitialState,
    this.customBadge,
    this.customEnemyName,
    this.customRuleBanner,
    this.modifiers = const [],
    this.matchMode,
    this.onFusionsDiscovered,
    this.onMatchRecorded,
  }) : _difficulty = initialDifficulty,
       _rng = Random(seed),
       discoveredFusions = sharedDiscoveredFusions ?? <String>{} {
    startStage(initialStage);
  }

  final ArenaVfxGame? vfxGame;
  final SlotAnchorRegistry? anchors;
  final Duration aiStepDelay;
  final Random _rng;
  final Set<String> discoveredFusions;
  final List<ElementType>? customPlayerDeck;
  final List<ElementType>? customEnemyDeck;
  final MatchConfig? customConfig;
  final MatchState? customInitialState;
  final String? customBadge;
  final String? customEnemyName;
  final String? customRuleBanner;
  final List<RuleModifier> modifiers;
  final MatchMode? matchMode;
  final void Function(Set<String> fusions)? onFusionsDiscovered;
  final MatchRecordedCallback? onMatchRecorded;

  static const Map<int, StageMeta> stages = {
    1: StageMeta(
      stage: 1,
      badge: 'Maç 1/3',
      enemyName: 'Çırak Bekçi',
      tipTitle: 'Kural 1: 3 Şerit',
      tipBody:
          'Kartı boş şeride indir. 2. turda karşısı boşsa rakibin 8 LP’sine direkt vur!',
      config: MatchConfig.onboarding1,
    ),
    2: StageMeta(
      stage: 2,
      badge: 'Maç 2/3',
      enemyName: 'Simya Çırağı',
      tipTitle: 'Kural 2: Canlı Füzyon',
      tipBody:
          'Öndeki 2 temel savaşçıyı üst üste koy → dev Füzyon Canavarı doğar!',
      config: MatchConfig.onboarding2,
    ),
    3: StageMeta(
      stage: 3,
      badge: 'Maç 3/3',
      enemyName: 'Gölge Düellocu',
      tipTitle: 'Kural 3: Tuzak & İptal',
      tipBody:
          'Arkaya gizli tuzak koy! 🌑 Gölge tuzağı rakibin tuzağını anında iptal eder.',
      config: MatchConfig.onboarding3,
    ),
    0: StageMeta(
      stage: 0,
      badge: 'Serbest',
      enemyName: 'Simya Düellocusu',
      tipTitle: '',
      tipBody: '',
      config: MatchConfig(),
    ),
  };

  late MatchState _state;
  late StageMeta _stageMeta;
  AiDifficulty _difficulty;
  DuelSelection? _selection;
  bool _aiBusy = false;
  bool _disposed = false;
  bool _matchRecorded = false;
  int _playerFusions = 0;
  int _playerTraps = 0;
  int _playerDirectDamage = 0;
  final Map<String, int> _playerFusionUsage = {};
  String? _statusMessage;
  final List<String> _logs = [];

  MatchState get state => _state;
  StageMeta get stageMeta => _stageMeta;
  int get stage => _stageMeta.stage;
  AiDifficulty get difficulty => _difficulty;
  DuelSelection? get selection => _selection;
  bool get aiBusy => _aiBusy;
  String? get statusMessage => _statusMessage;
  List<String> get logs => List.unmodifiable(_logs);
  bool get isTournamentMatch =>
      customConfig != null || customInitialState != null;

  bool get canPlayerAct =>
      !_aiBusy &&
      !_state.isGameOver &&
      _state.chain == null &&
      _state.activeSide == PlayerSide.player;

  String get difficultyLabel => switch (_difficulty) {
    AiDifficulty.easy => '🤖 Kolay',
    AiDifficulty.normal => '🤖 Orta',
    AiDifficulty.hard => '🤖 Zor',
  };

  MatchMode get _resolvedMatchMode {
    if (matchMode != null) return matchMode!;
    if (customInitialState != null) return MatchMode.dailyPuzzle;
    if (customConfig != null) return MatchMode.tournament;
    return stage > 0 ? MatchMode.onboarding : MatchMode.freeDuel;
  }

  void startStage(int stageNum) {
    final baseMeta = stages[stageNum] ?? stages[0]!;
    _stageMeta = StageMeta(
      stage: baseMeta.stage,
      badge: customBadge ?? baseMeta.badge,
      enemyName: customEnemyName ?? baseMeta.enemyName,
      tipTitle: customRuleBanner != null
          ? (customInitialState != null ? 'Bulmaca Hedefi' : 'Turnuva Kuralı')
          : baseMeta.tipTitle,
      tipBody: customRuleBanner ?? baseMeta.tipBody,
      config: customInitialState?.config ?? customConfig ?? baseMeta.config,
    );
    _selection = null;
    _aiBusy = false;
    _matchRecorded = false;
    _playerFusions = 0;
    _playerTraps = 0;
    _playerDirectDamage = 0;
    _playerFusionUsage.clear();
    _statusMessage = null;
    _logs.clear();

    if (customInitialState != null) {
      _state = customInitialState!;
      _pushLog('🧩 ${_stageMeta.enemyName}: Tek turda bitir!');
      notifyListeners();
      return;
    }

    if (stageNum == 1 && customConfig == null) {
      _state = MatchEngine.createMatch(
        config: _stageMeta.config,
        playerOpeningHand: [
          ElementType.fire,
          ElementType.lightning,
          ElementType.iron,
          ElementType.fire,
        ],
        enemyOpeningHand: [
          ElementType.iron,
          ElementType.shadow,
          ElementType.iron,
        ],
        seed: _rng.nextInt(100000),
      );
      _pushLog('🎓 Maç 1/3: Sadece 3 Şerit! Boş şeritten rakibe vur.');
    } else if (stageNum == 2 && customConfig == null) {
      _state = MatchEngine.createMatch(
        config: _stageMeta.config,
        playerOpeningHand: [
          ElementType.fire,
          ElementType.iron,
          ElementType.lightning,
          ElementType.shadow,
        ],
        enemyOpeningHand: [
          ElementType.iron,
          ElementType.shadow,
          ElementType.fire,
        ],
        seed: _rng.nextInt(100000),
      );
      _pushLog('🎓 Maç 2/3: Canlı Füzyon açıldı! 2 savaşçıyı birleştir.');
    } else if (stageNum == 3 && customConfig == null) {
      _state = MatchEngine.createMatch(
        config: _stageMeta.config,
        playerOpeningHand: [
          ElementType.fire,
          ElementType.iron,
          ElementType.shadow,
          ElementType.lightning,
        ],
        enemyOpeningHand: [
          ElementType.iron,
          ElementType.fire,
          ElementType.shadow,
        ],
        seed: _rng.nextInt(100000),
      );
      _pushLog('🎓 Maç 3/3: Gizli Tuzaklar & 🌑 Gölge İptali açıldı!');
    } else {
      final fallbackPool = [
        for (var i = 0; i < 3; i++) ...ElementType.values,
      ];
      _state = MatchEngine.createMatch(
        config: _stageMeta.config,
        playerDeck: customPlayerDeck ?? fallbackPool,
        enemyDeck: customEnemyDeck ?? fallbackPool,
        seed: _rng.nextInt(100000),
      );
      _pushLog('⚔️ ${_stageMeta.badge}: ${_stageMeta.enemyName} ($difficultyLabel)');
    }

    notifyListeners();
  }

  void cycleDifficulty() {
    if (isTournamentMatch) return;
    const order = [AiDifficulty.easy, AiDifficulty.normal, AiDifficulty.hard];
    _difficulty = order[(order.indexOf(_difficulty) + 1) % order.length];
    _pushLog('AI zorluğu: $difficultyLabel');
    notifyListeners();
  }

  void selectHand(int index) {
    if (!canPlayerAct) return;
    if (_selection?.kind == SelectionKind.hand && _selection?.index == index) {
      _selection = null;
    } else {
      _selection = DuelSelection(kind: SelectionKind.hand, index: index);
    }
    _statusMessage = null;
    notifyListeners();
  }

  void selectUnit(int lane) {
    if (!canPlayerAct) return;
    final unit = _state.player.units[lane];
    if (unit == null) return;

    if (_selection?.kind == SelectionKind.unit && _selection!.index != lane) {
      final src = _state.player.units[_selection!.index];
      if (_state.config.allowFusion &&
          _state.apRemaining > 0 &&
          src != null &&
          !src.isFusion &&
          !unit.isFusion) {
        fuse(_selection!.index, lane);
        return;
      }
    }

    if (_selection?.kind == SelectionKind.unit && _selection?.index == lane) {
      _selection = null;
    } else {
      _selection = DuelSelection(kind: SelectionKind.unit, index: lane);
    }
    _statusMessage = null;
    notifyListeners();
  }

  void clearSelection() {
    _selection = null;
    _statusMessage = null;
    notifyListeners();
  }

  bool summon(int handIndex, int lane) => _dispatchPlayerAction(
    SummonAction(PlayerSide.player, handIndex: handIndex, lane: lane),
  );

  bool setTrap(int handIndex, int trapSlot) => _dispatchPlayerAction(
    SetTrapAction(PlayerSide.player, handIndex: handIndex, trapSlot: trapSlot),
  );

  bool fuse(int sourceLane, int targetLane) => _dispatchPlayerAction(
    FuseAction(
      PlayerSide.player,
      sourceLane: sourceLane,
      targetLane: targetLane,
    ),
  );

  bool attack(int lane) =>
      _dispatchPlayerAction(AttackAction(PlayerSide.player, lane: lane));

  bool chainActivateTrap(int trapSlot) {
    if (_state.chain?.waitingFor != PlayerSide.player) return false;
    return _applyAndScheduleAi(
      ChainActivateTrapAction(PlayerSide.player, trapSlot: trapSlot),
    );
  }

  bool chainPass() {
    if (_state.chain?.waitingFor != PlayerSide.player) return false;
    return _applyAndScheduleAi(const ChainPassAction(PlayerSide.player));
  }

  bool endTurn() {
    if (!canPlayerAct) return false;
    return _applyAndScheduleAi(const EndTurnAction(PlayerSide.player));
  }

  void onTapPlayerLane(int lane) {
    if (!canPlayerAct) return;
    final existing = _state.player.units[lane];
    if (_selection?.kind == SelectionKind.hand) {
      if (existing == null) {
        summon(_selection!.index, lane);
      } else {
        selectUnit(lane);
      }
      return;
    }
    if (existing != null) selectUnit(lane);
  }

  void onTapPlayerTrap(int trapSlot) {
    if (!canPlayerAct || !_state.config.allowTraps) return;
    if (_selection?.kind == SelectionKind.hand &&
        _state.player.traps[trapSlot] == null) {
      setTrap(_selection!.index, trapSlot);
    }
  }

  void onTapEnemyLane(int lane) {
    if (!canPlayerAct) return;
    if (_selection?.kind == SelectionKind.unit && _selection!.index == lane) {
      attack(lane);
    } else if (_state.turn > 1 &&
        _state.player.units[lane] != null &&
        !_state.player.units[lane]!.hasAttacked) {
      attack(lane);
    }
  }

  bool _dispatchPlayerAction(MatchAction action) {
    if (!canPlayerAct) return false;
    return _applyAndScheduleAi(action);
  }

  bool _applyAndScheduleAi(MatchAction action) {
    final res = MatchEngine.apply(_state, action, modifiers: modifiers);
    if (!res.isOk) {
      _statusMessage = res.error;
      notifyListeners();
      return false;
    }

    _state = res.nextState;
    _selection = null;
    _statusMessage = null;
    _processEvents(res.events);
    notifyListeners();

    _maybeRunAi();
    return true;
  }

  void _maybeRunAi() {
    if (_disposed || _state.isGameOver) {
      _aiBusy = false;
      return;
    }

    final needsAiChain =
        _state.chain != null && _state.chain!.waitingFor == PlayerSide.enemy;
    final needsAiTurn =
        _state.chain == null && _state.activeSide == PlayerSide.enemy;

    if (!needsAiChain && !needsAiTurn) {
      if (_aiBusy) {
        _aiBusy = false;
        notifyListeners();
      }
      return;
    }

    if (_aiBusy) return;
    _aiBusy = true;
    notifyListeners();
    unawaited(_driveAiLoop());
  }

  Future<void> _driveAiLoop() async {
    while (!_disposed && !_state.isGameOver) {
      final needsAiChain =
          _state.chain != null && _state.chain!.waitingFor == PlayerSide.enemy;
      final needsAiTurn =
          _state.chain == null && _state.activeSide == PlayerSide.enemy;
      if (!needsAiChain && !needsAiTurn) break;

      if (aiStepDelay > Duration.zero) {
        await Future<void>.delayed(aiStepDelay);
        if (_disposed || _state.isGameOver) break;
      }

      final action = _pickAiAction();
      final res = MatchEngine.apply(_state, action, modifiers: modifiers);
      if (!res.isOk) {
        final fallback = _state.chain != null
            ? const ChainPassAction(PlayerSide.enemy)
            : const EndTurnAction(PlayerSide.enemy);
        final fbRes = MatchEngine.apply(_state, fallback, modifiers: modifiers);
        if (!fbRes.isOk) break;
        _state = fbRes.nextState;
        _processEvents(fbRes.events);
      } else {
        _state = res.nextState;
        _processEvents(res.events);
      }

      notifyListeners();
    }

    if (!_disposed) {
      _aiBusy = false;
      notifyListeners();
    }
  }

  MatchAction _pickAiAction() {
    if (stage == 1 && !isTournamentMatch && _state.chain == null && _state.apRemaining <= 1) {
      final aiUnits = _state.enemy.units;
      if (_state.turn > 1) {
        for (var i = 0; i < 3; i++) {
          if (aiUnits[i] != null && !aiUnits[i]!.hasAttacked) {
            return AttackAction(PlayerSide.enemy, lane: i);
          }
        }
      }
      return const EndTurnAction(PlayerSide.enemy);
    }

    if (stage == 3 && !isTournamentMatch && _state.turn == 1 && _state.chain == null) {
      if (_state.apRemaining == 2) {
        final ironIdx = _state.enemy.hand.indexOf(ElementType.iron);
        final emptyLane = [2, 1, 0].firstWhere(
          (i) => _state.enemy.units[i] == null,
          orElse: () => -1,
        );
        if (ironIdx != -1 && emptyLane != -1) {
          return SummonAction(
            PlayerSide.enemy,
            handIndex: ironIdx,
            lane: emptyLane,
          );
        }
      }
      if (_state.apRemaining == 1) {
        final fireIdx = _state.enemy.hand.indexOf(ElementType.fire);
        if (fireIdx != -1 && _state.enemy.traps[0] == null) {
          return SetTrapAction(
            PlayerSide.enemy,
            handIndex: fireIdx,
            trapSlot: 0,
          );
        }
      }
    }

    final effDiff = (stage > 0 && !isTournamentMatch)
        ? AiDifficulty.easy
        : _difficulty;
    return DuelAi.nextAction(
      _state,
      side: PlayerSide.enemy,
      difficulty: effDiff,
      random: _rng,
    );
  }

  void _processEvents(List<MatchEvent> events) {
    final newlyDiscovered = <String>{};
    for (final ev in events) {
      switch (ev) {
        case FusionCompletedEvent():
          if (ev.fusion.fusionKey != null) {
            if (discoveredFusions.add(ev.fusion.fusionKey!)) {
              newlyDiscovered.add(ev.fusion.fusionKey!);
            }
            if (ev.side == PlayerSide.player) {
              _playerFusions++;
              _playerFusionUsage[ev.fusion.fusionKey!] =
                  (_playerFusionUsage[ev.fusion.fusionKey!] ?? 0) + 1;
            }
          }
          _pushLog(
            '✨ ${ev.side == PlayerSide.player ? 'Sen' : 'Rakip'} Füzyon: ${ev.fusion.icon} ${ev.fusion.name} (${ev.fusion.atk}/${ev.fusion.hp})',
          );
          _triggerVfx(
            '${ev.side.name}-unit-${ev.targetLane}',
            (offset) => vfxGame?.playFusionBurst(offset),
          );
        case TrapRevealedEvent():
          if (ev.owner == PlayerSide.player) _playerTraps++;
          final el = ElementsCatalog.of(ev.element);
          _pushLog(
            '🃏 ${ev.owner == PlayerSide.player ? 'Sen' : 'Rakip'} açtı: ${el.icon} ${el.trapName}',
          );
          _triggerVfx(
            '${ev.owner.name}-trap-${ev.trapSlot}',
            (offset) => vfxGame?.playTrapWave(offset),
          );
        case TrapResolvedEvent():
          if (ev.summary.isNotEmpty) {
            final el = ElementsCatalog.of(ev.element);
            _pushLog('${el.icon} ${ev.summary}');
          }
        case UnitDamagedEvent():
          _triggerVfx(
            '${ev.side.name}-unit-${ev.lane}',
            (offset) => vfxGame?.playImpactSparks(offset, AlchemyTheme.emberRed),
          );
        case UnitDestroyedEvent():
          _pushLog('💀 ${ev.unitName} yok oldu!');
          _triggerVfx(
            '${ev.side.name}-unit-${ev.lane}',
            (offset) => vfxGame?.playAshScatter(offset),
          );
        case UnitRebornEvent():
          _pushLog('🦅 ${ev.unitName} 3/3 olarak yeniden doğdu!');
          _triggerVfx(
            '${ev.side.name}-unit-${ev.lane}',
            (offset) => vfxGame?.playFusionBurst(offset),
          );
        case LpChangedEvent():
          if (ev.side == PlayerSide.enemy && ev.delta < 0) {
            _playerDirectDamage += -ev.delta;
          }
          final who = ev.side == PlayerSide.player ? 'Sen' : 'Rakip';
          final sign = ev.delta > 0 ? '+${ev.delta}' : '${ev.delta}';
          _pushLog('💥 $who $sign LP (${ev.newLp} LP)');
          _triggerVfx(
            '${ev.side.name}-lp',
            (offset) => vfxGame?.playImpactSparks(
              offset,
              ev.delta > 0 ? AlchemyTheme.venomEmerald : AlchemyTheme.emberRed,
            ),
          );
        case UnitSummonedEvent():
          _pushLog(
            '${ev.side == PlayerSide.player ? 'Sen' : 'Rakip'}: ${ev.unit.icon} ${ev.unit.name} (Şerit ${ev.lane + 1})',
          );
        case TrapSetEvent():
          _pushLog(
            '${ev.side == PlayerSide.player ? 'Sen' : 'Rakip'}: 🃏 Gizli Tuzak kurdu',
          );
        case TrapBrokenEvent():
          final el = ElementsCatalog.of(ev.element);
          _pushLog('💥 ${el.icon} ${el.trapName} tuzağı kırıldı!');
        case TurnChangedEvent():
          if (ev.activeSide == PlayerSide.player) {
            _pushLog('🔔 Tur ${ev.turn} • Senin sıran (${_state.apRemaining} Hamle)');
          }
        case MatchEndedEvent():
          _pushLog(
            ev.winner == MatchWinner.player
                ? '🏆 Zafer! Rakibi yendin!'
                : '💥 Maç bitti!',
          );
          if (!_matchRecorded) {
            _matchRecorded = true;
            final now = DateTime.now().toUtc();
            onMatchRecorded?.call(
              MatchRecord(
                id: 'm_${now.microsecondsSinceEpoch}',
                mode: _resolvedMatchMode,
                opponentName: _stageMeta.enemyName,
                winner: ev.winner,
                turnsPlayed: _state.turn,
                remainingLp: _state.player.lp,
                fusionsPerformed: _playerFusions,
                trapsActivated: _playerTraps,
                playedAtIso: now.toIso8601String(),
              ),
              fusionCounts: Map<String, int>.from(_playerFusionUsage),
              directDamageDealt: _playerDirectDamage,
            );
          }
        case CardDrawnEvent() || AttackDeclaredEvent() || ChainLinkNegatedEvent():
          break;
      }
    }
    if (newlyDiscovered.isNotEmpty) {
      onFusionsDiscovered?.call(newlyDiscovered);
    }
  }

  void _triggerVfx(String anchorId, void Function(Offset) fn) {
    if (vfxGame == null || anchors == null) return;
    final offset = anchors!.centerOf(anchorId);
    if (offset != null) fn(offset);
  }

  void _pushLog(String msg) {
    _logs.insert(0, msg);
    if (_logs.length > 4) _logs.removeLast();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
