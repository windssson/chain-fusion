import 'package:flame/game.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/alchemy_theme.dart';
import '../../core/data/elements_catalog.dart';
import '../../core/engine/models/element_type.dart';
import '../../core/engine/models/match_models.dart';
import '../../core/engine/models/player_stats.dart';
import '../../core/engine/modifiers/rule_modifier.dart';
import '../../vfx/arena_vfx_game.dart';
import '../../vfx/slot_anchor_registry.dart';
import 'duel_controller.dart';
import 'widgets/chain_panel.dart';
import 'widgets/duel_card_widget.dart';

/// Playable vertical Dark Fantasy 3-Lane Duel Arena scaled with `ScreenUtil`.
/// Powers 3-Mini-Match Onboarding, Free Duel, Daily Puzzles, and Tournament.
class DuelScreen extends StatefulWidget {
  const DuelScreen({
    super.key,
    this.initialStage = 1,
    this.initialDifficulty = AiDifficulty.easy,
    this.sharedDiscoveredFusions,
    this.aiStepDelay = const Duration(milliseconds: 420),
    this.seed,
    this.customPlayerDeck,
    this.customEnemyDeck,
    this.customConfig,
    this.customInitialState,
    this.customBadge,
    this.customEnemyName,
    this.customRuleBanner,
    this.modifiers = const [],
    this.matchMode,
    this.returnResultOnFinish = false,
    this.onFusionsDiscovered,
    this.onMatchRecorded,
  });

  final int initialStage;
  final AiDifficulty initialDifficulty;
  final Set<String>? sharedDiscoveredFusions;
  final Duration aiStepDelay;
  final int? seed;
  final List<ElementType>? customPlayerDeck;
  final List<ElementType>? customEnemyDeck;
  final MatchConfig? customConfig;
  final MatchState? customInitialState;
  final String? customBadge;
  final String? customEnemyName;
  final String? customRuleBanner;
  final List<RuleModifier> modifiers;
  final MatchMode? matchMode;
  final bool returnResultOnFinish;
  final void Function(Set<String> fusions)? onFusionsDiscovered;
  final MatchRecordedCallback? onMatchRecorded;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  late final ArenaVfxGame _vfxGame;
  late final SlotAnchorRegistry _anchors;
  late final DuelController _controller;

  @override
  void initState() {
    super.initState();
    _vfxGame = ArenaVfxGame(seed: widget.seed);
    _anchors = SlotAnchorRegistry();
    _controller = DuelController(
      initialStage: widget.initialStage,
      initialDifficulty: widget.initialDifficulty,
      vfxGame: _vfxGame,
      anchors: _anchors,
      aiStepDelay: widget.aiStepDelay,
      seed: widget.seed,
      sharedDiscoveredFusions: widget.sharedDiscoveredFusions,
      customPlayerDeck: widget.customPlayerDeck,
      customEnemyDeck: widget.customEnemyDeck,
      customConfig: widget.customConfig,
      customInitialState: widget.customInitialState,
      customBadge: widget.customBadge,
      customEnemyName: widget.customEnemyName,
      customRuleBanner: widget.customRuleBanner,
      modifiers: widget.modifiers,
      matchMode: widget.matchMode,
      onFusionsDiscovered: widget.onFusionsDiscovered,
      onMatchRecorded: widget.onMatchRecorded,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final s = _controller.state;

        return Scaffold(
          body: Stack(
            key: _anchors.overlayKey,
            children: [
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 460.w),
                    child: Column(
                      children: [
                        _buildTopBar(s),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 14.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (s.isGameOver) ...[
                                  _buildGameOverCard(s),
                                  SizedBox(height: 10.h),
                                ] else if (s.chain != null) ...[
                                  ChainPanel(
                                    state: s,
                                    onActivateTrap: _controller.chainActivateTrap,
                                    onPass: _controller.chainPass,
                                  ),
                                  SizedBox(height: 10.h),
                                ] else ...[
                                  if (_controller.stageMeta.tipBody.isNotEmpty) ...[
                                    _buildOnboardingBanner(),
                                    SizedBox(height: 8.h),
                                  ],
                                  _buildEnemyBar(s),
                                  SizedBox(height: 8.h),
                                  _buildEnemyLanes(s),
                                  SizedBox(height: 8.h),
                                  _buildCenterDivider(s),
                                  SizedBox(height: 8.h),
                                  _buildPlayerLanes(s),
                                  if (s.config.allowTraps) ...[
                                    SizedBox(height: 8.h),
                                    _buildPlayerTrapRow(s),
                                  ],
                                  SizedBox(height: 10.h),
                                  _buildPlayerControlBar(s),
                                  SizedBox(height: 10.h),
                                  _buildHandTray(s),
                                  if (_controller.statusMessage != null) ...[
                                    SizedBox(height: 8.h),
                                    Text(
                                      '⚠️ ${_controller.statusMessage!}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w700,
                                        color: AlchemyTheme.alchemyGold,
                                      ),
                                    ),
                                  ],
                                ],
                                SizedBox(height: 10.h),
                                _buildRecentLogs(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: GameWidget(game: _vfxGame),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(MatchState s) {
    return Container(
      margin: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 2.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, size: 20.sp),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 32.w, minHeight: 32.h),
            tooltip: 'Geri',
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.alchemyGold,
                        borderRadius: BorderRadius.circular(99.r),
                      ),
                      child: Text(
                        _controller.stageMeta.badge,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      'Tur ${s.turn}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  s.activeSide == PlayerSide.player
                      ? 'Senin Sıran • ⚡ ${s.apRemaining}/${s.config.apPerTurn} Hamle'
                      : '🧙‍♂️ Rakip Oynuyor...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          if (!_controller.isTournamentMatch) ...[
            _TopMiniBtn(
              label: _controller.difficultyLabel,
              onTap: _controller.cycleDifficulty,
            ),
            SizedBox(width: 6.w),
          ],
          _TopMiniBtn(
            label: '📖',
            onTap: () {
              GoRouter.maybeOf(context)?.push(
                AppRoutes.codex,
                extra: _controller.discoveredFusions,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOnboardingBanner() {
    final meta = _controller.stageMeta;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AlchemyTheme.alchemyGold.withAlpha(24),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AlchemyTheme.alchemyGold.withAlpha(140)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.tipTitle,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w900,
                    color: AlchemyTheme.alchemyGold,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  meta.tipBody,
                  style: TextStyle(fontSize: 11.sp),
                ),
              ],
            ),
          ),
          if (!_controller.isTournamentMatch && _controller.stage > 0) ...[
            SizedBox(width: 8.w),
            TextButton(
              onPressed: () => _controller.startStage(0),
              style: TextButton.styleFrom(
                foregroundColor: AlchemyTheme.alchemyGold,
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Serbest →',
                style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEnemyBar(MatchState s) {
    return Container(
      key: _anchors.keyFor('enemy-lp'),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          Text('🧙‍♂️', style: TextStyle(fontSize: 18.sp)),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _controller.stageMeta.enemyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'El: ${s.enemy.hand.length} • Tuzak: ${s.enemy.trapCount}',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AlchemyTheme.emberRed.withAlpha(40),
              borderRadius: BorderRadius.circular(99.r),
              border: Border.all(color: AlchemyTheme.emberRed),
            ),
            child: Text(
              '❤️ ${s.enemy.lp}/${s.enemy.maxLp}',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFFCA5A5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnemyLanes(MatchState s) {
    final sel = _controller.selection;
    return Row(
      children: [
        for (var lane = 0; lane < 3; lane++) ...[
          Expanded(
            child: DragTarget<DuelDragData>(
              onWillAcceptWithDetails: (details) =>
                  details.data.isUnit &&
                  details.data.index == lane &&
                  s.turn > 1 &&
                  _controller.canPlayerAct,
              onAcceptWithDetails: (details) => _controller.attack(lane),
              builder: (context, candidateData, _) {
                final unit = s.enemy.units[lane];
                final playerUnit = s.player.units[lane];
                final canHitThisLane =
                    _controller.canPlayerAct &&
                    s.turn > 1 &&
                    playerUnit != null &&
                    !playerUnit.hasAttacked;
                final isSelectedLane =
                    sel?.kind == SelectionKind.unit && sel?.index == lane;
                final highlight =
                    candidateData.isNotEmpty ||
                    (isSelectedLane && canHitThisLane);

                return SizedBox(
                  key: _anchors.keyFor('enemy-unit-$lane'),
                  height: 94.h,
                  child: unit != null
                      ? BoardUnitCard(
                          unit: unit,
                          isPlayer: false,
                          selected: false,
                          canAttack: false,
                          isHighlightTarget: highlight,
                          onTap: () => _controller.onTapEnemyLane(lane),
                        )
                      : GestureDetector(
                          onTap: () => _controller.onTapEnemyLane(lane),
                          child: Container(
                            decoration: BoxDecoration(
                              color: highlight
                                  ? AlchemyTheme.emberRed.withAlpha(45)
                                  : AlchemyTheme.stoneCard.withAlpha(110),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: highlight
                                    ? AlchemyTheme.emberRed
                                    : AlchemyTheme.stoneBorder,
                                width: highlight ? 2.r : 1.r,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                highlight ? '💥 LP VUR!' : 'Şerit ${lane + 1}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  color: highlight
                                      ? const Color(0xFFFCA5A5)
                                      : AlchemyTheme.mutedAsh,
                                ),
                              ),
                            ),
                          ),
                        ),
                );
              },
            ),
          ),
          if (lane < 2) SizedBox(width: 8.w),
        ],
      ],
    );
  }

  Widget _buildCenterDivider(MatchState s) {
    final hint = s.turn == 1
        ? '1. Tur: Savaşçıları diz (saldırı 2. turda açılır)'
        : (s.config.allowFusion
              ? 'Şerit 1–3 • Sürükle veya dokun: Saldır / Füzyon'
              : 'Şerit 1–3 • Karşısı boşsa direkt LP’ye vur!');
    return Row(
      children: [
        const Expanded(child: Divider(color: AlchemyTheme.stoneBorder)),
        Flexible(
          flex: 6,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: AlchemyTheme.mutedAsh,
              ),
            ),
          ),
        ),
        const Expanded(child: Divider(color: AlchemyTheme.stoneBorder)),
      ],
    );
  }

  Widget _buildPlayerLanes(MatchState s) {
    final sel = _controller.selection;

    return Row(
      children: [
        for (var lane = 0; lane < 3; lane++) ...[
          Expanded(
            child: DragTarget<DuelDragData>(
              onWillAcceptWithDetails: (details) {
                if (!_controller.canPlayerAct || s.apRemaining <= 0) {
                  return false;
                }
                final targetUnit = s.player.units[lane];
                if (!details.data.isUnit) {
                  return targetUnit == null;
                }
                if (!s.config.allowFusion || details.data.index == lane) {
                  return false;
                }
                final srcUnit = s.player.units[details.data.index];
                return srcUnit != null &&
                    targetUnit != null &&
                    !srcUnit.isFusion &&
                    !targetUnit.isFusion;
              },
              onAcceptWithDetails: (details) {
                if (!details.data.isUnit) {
                  _controller.summon(details.data.index, lane);
                } else {
                  _controller.fuse(details.data.index, lane);
                }
              },
              builder: (context, candidateData, _) {
                final unit = s.player.units[lane];
                final isSelected =
                    sel?.kind == SelectionKind.unit && sel?.index == lane;
                final canSummonHere =
                    sel?.kind == SelectionKind.hand &&
                    unit == null &&
                    s.apRemaining > 0;
                final canFuseHere =
                    sel?.kind == SelectionKind.unit &&
                    sel!.index != lane &&
                    s.config.allowFusion &&
                    s.apRemaining > 0 &&
                    unit != null &&
                    !unit.isFusion &&
                    s.player.units[sel.index] != null &&
                    !s.player.units[sel.index]!.isFusion;
                final canAttack =
                    _controller.canPlayerAct &&
                    s.turn > 1 &&
                    unit != null &&
                    !unit.hasAttacked;

                final highlight =
                    candidateData.isNotEmpty || canSummonHere || canFuseHere;

                final slotChild = SizedBox(
                  key: _anchors.keyFor('player-unit-$lane'),
                  height: 98.h,
                  child: unit != null
                      ? BoardUnitCard(
                          unit: unit,
                          isPlayer: true,
                          selected: isSelected,
                          canAttack: canAttack,
                          isHighlightTarget: highlight,
                          onTap: () => _controller.onTapPlayerLane(lane),
                        )
                      : GestureDetector(
                          onTap: () => _controller.onTapPlayerLane(lane),
                          child: Container(
                            decoration: BoxDecoration(
                              color: highlight
                                  ? AlchemyTheme.venomEmerald.withAlpha(35)
                                  : AlchemyTheme.stoneCard.withAlpha(110),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: highlight
                                    ? AlchemyTheme.venomEmerald
                                    : AlchemyTheme.stoneBorder,
                                width: highlight ? 2.r : 1.r,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                highlight ? '+ İndir' : 'Şerit ${lane + 1}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  color: highlight
                                      ? AlchemyTheme.venomEmerald
                                      : AlchemyTheme.mutedAsh,
                                ),
                              ),
                            ),
                          ),
                        ),
                );

                if (unit == null || !_controller.canPlayerAct) {
                  return slotChild;
                }

                return Draggable<DuelDragData>(
                  data: DuelDragData.unit(lane),
                  feedback: Material(
                    color: Colors.transparent,
                    child: SizedBox(
                      width: 96.w,
                      height: 94.h,
                      child: BoardUnitCard(
                        unit: unit,
                        isPlayer: true,
                        selected: true,
                        canAttack: canAttack,
                        isHighlightTarget: false,
                        onTap: () {},
                      ),
                    ),
                  ),
                  childWhenDragging: Opacity(opacity: 0.4, child: slotChild),
                  child: slotChild,
                );
              },
            ),
          ),
          if (lane < 2) SizedBox(width: 8.w),
        ],
      ],
    );
  }

  Widget _buildPlayerTrapRow(MatchState s) {
    final sel = _controller.selection;
    return Row(
      children: [
        for (var slot = 0; slot < 2; slot++) ...[
          Expanded(
            child: DragTarget<DuelDragData>(
              onWillAcceptWithDetails: (details) =>
                  !details.data.isUnit &&
                  _controller.canPlayerAct &&
                  s.apRemaining > 0 &&
                  s.player.traps[slot] == null,
              onAcceptWithDetails: (details) =>
                  _controller.setTrap(details.data.index, slot),
              builder: (context, candidateData, _) {
                final trap = s.player.traps[slot];
                final canSetHere =
                    sel?.kind == SelectionKind.hand &&
                    trap == null &&
                    s.apRemaining > 0;
                final highlight = candidateData.isNotEmpty || canSetHere;
                final def = trap != null
                    ? ElementsCatalog.of(trap.element)
                    : null;

                return GestureDetector(
                  key: _anchors.keyFor('player-trap-$slot'),
                  onTap: () => _controller.onTapPlayerTrap(slot),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: trap != null
                          ? AlchemyTheme.mysticPurple.withAlpha(45)
                          : (highlight
                                ? AlchemyTheme.mysticPurple.withAlpha(30)
                                : AlchemyTheme.stoneCard.withAlpha(110)),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: trap != null || highlight
                            ? AlchemyTheme.mysticPurple
                            : AlchemyTheme.stoneBorder,
                        width: highlight ? 1.8.r : 1.r,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          def != null ? def.icon : '🃏',
                          style: TextStyle(fontSize: 14.sp),
                        ),
                        SizedBox(width: 6.w),
                        Flexible(
                          child: Text(
                            def != null
                                ? '${def.trapName} (${def.trapBadge})'
                                : (highlight ? '+ Tuzak Kur' : 'Tuzak Yuvası'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w800,
                              color: def != null || highlight
                                  ? const Color(0xFFE9D5FF)
                                  : AlchemyTheme.mutedAsh,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (slot == 0) SizedBox(width: 8.w),
        ],
      ],
    );
  }

  Widget _buildPlayerControlBar(MatchState s) {
    return Container(
      key: _anchors.keyFor('player-lp'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.venomEmerald.withAlpha(35),
                      borderRadius: BorderRadius.circular(99.r),
                      border: Border.all(color: AlchemyTheme.venomEmerald),
                    ),
                    child: Text(
                      '❤️ ${s.player.lp}/${s.player.maxLp}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF6EE7B7),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '⚡ ${s.apRemaining}/${s.config.apPerTurn}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w900,
                      color: AlchemyTheme.alchemyGold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          FilledButton(
            onPressed: _controller.canPlayerAct ? _controller.endTurn : null,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Turu Bitir ⏭️',
              style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandTray(MatchState s) {
    if (s.player.hand.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Text(
          'Elinde kart kalmadı — Turu bitirip yeni kart çek.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.sp, color: AlchemyTheme.mutedAsh),
        ),
      );
    }

    final sel = _controller.selection;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < s.player.hand.length; i++) ...[
            Builder(
              builder: (_) {
                final el = s.player.hand[i];
                final card = HandCardWidget(
                  element: el,
                  selected: sel?.kind == SelectionKind.hand && sel?.index == i,
                  showTrapBadge: s.config.allowTraps,
                  onTap: () => _controller.selectHand(i),
                );
                if (!_controller.canPlayerAct || s.apRemaining <= 0) {
                  return card;
                }
                return Draggable<DuelDragData>(
                  data: DuelDragData.hand(i),
                  feedback: Material(
                    color: Colors.transparent,
                    child: HandCardWidget(
                      element: el,
                      selected: true,
                      showTrapBadge: s.config.allowTraps,
                      onTap: () {},
                    ),
                  ),
                  childWhenDragging: Opacity(opacity: 0.35, child: card),
                  child: card,
                );
              },
            ),
            if (i < s.player.hand.length - 1) SizedBox(width: 8.w),
          ],
        ],
      ),
    );
  }

  Widget _buildGameOverCard(MatchState s) {
    final won = s.winner == MatchWinner.player;
    final st = _controller.stage;
    final nextStage = (won && st >= 1 && st < 3) ? st + 1 : 0;

    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: won ? AlchemyTheme.alchemyGold : AlchemyTheme.emberRed,
          width: 2.r,
        ),
      ),
      child: Column(
        children: [
          Text(won ? '🏆' : '💥', style: TextStyle(fontSize: 40.sp)),
          SizedBox(height: 8.h),
          Text(
            won
                ? (_controller.isTournamentMatch
                      ? 'TUR KAZANILDI!'
                      : (st > 0 ? 'MAÇ $st/3 TAMAMLANDI!' : 'ZAFER! RAKİBİ YENDİN!'))
                : 'YENİLDİN!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 19.sp, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 6.h),
          Text(
            won
                ? 'Tur ${s.turn} • Kalan Can: ${s.player.lp} LP • Keşfedilen Füzyon: ${_controller.discoveredFusions.length}/21'
                : 'Boş şeritleri koruyup doğru anda füzyon ve tuzakla rövanş al!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5.sp, color: AlchemyTheme.mutedAsh),
          ),
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (widget.returnResultOnFinish || _controller.isTournamentMatch) {
                  context.pop(s.winner ?? MatchWinner.enemy);
                } else {
                  _controller.startStage(won ? nextStage : st);
                }
              },
              child: Text(
                widget.returnResultOnFinish || _controller.isTournamentMatch
                    ? (won ? 'Ödülünü Al & Devam Et 🏆' : 'Geri Dön')
                    : (won
                          ? (st == 1
                                ? 'Maç 2/3: Canlı Füzyon Aç ✨'
                                : (st == 2
                                      ? 'Maç 3/3: Tuzaklar Aç 🃏'
                                      : (st == 3
                                            ? 'Serbest Düelloya Geç ⚔️'
                                            : 'Yeni Düello ⚔️')))
                          : 'Tekrar Dene 🔄'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLogs() {
    return Container(
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard.withAlpha(150),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SON HAMLELER',
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w800,
              color: AlchemyTheme.mutedAsh,
              letterSpacing: 0.8,
            ),
          ),
          SizedBox(height: 4.h),
          for (final log in _controller.logs)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 1.5.h),
              child: Text(
                log,
                style: TextStyle(fontSize: 11.sp),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopMiniBtn extends StatelessWidget {
  const _TopMiniBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: AlchemyTheme.obsidianBg,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: AlchemyTheme.stoneBorder),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
