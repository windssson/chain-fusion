import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/elements_catalog.dart';
import '../../core/engine/models/match_models.dart';
import '../../vfx/arena_vfx_game.dart';
import '../../vfx/slot_anchor_registry.dart';
import '../codex/fusion_codex_screen.dart';
import 'duel_controller.dart';
import 'widgets/chain_panel.dart';
import 'widgets/duel_card_widget.dart';

/// Playable vertical Dark Fantasy 3-Lane Duel Arena with:
/// - Transparent Flame VFX overlay (`ArenaVfxGame`) anchored to live slots
/// - Drag-and-Drop (`Draggable` + `DragTarget`) AND Tap-to-Select controls
/// - 3-Mini-Match progressive onboarding + Free Duel mode
/// - Inline Visual VS Chain panel (zero clipping)
class DuelScreen extends StatefulWidget {
  const DuelScreen({
    super.key,
    this.initialStage = 1,
    this.sharedDiscoveredFusions,
    this.aiStepDelay = const Duration(milliseconds: 420),
    this.seed,
  });

  final int initialStage;
  final Set<String>? sharedDiscoveredFusions;
  final Duration aiStepDelay;
  final int? seed;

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
      vfxGame: _vfxGame,
      anchors: _anchors,
      aiStepDelay: widget.aiStepDelay,
      seed: widget.seed,
      sharedDiscoveredFusions: widget.sharedDiscoveredFusions,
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
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        _buildTopBar(s),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (s.isGameOver) ...[
                                  _buildGameOverCard(s),
                                  const SizedBox(height: 10),
                                ] else if (s.chain != null) ...[
                                  ChainPanel(
                                    state: s,
                                    onActivateTrap: _controller.chainActivateTrap,
                                    onPass: _controller.chainPass,
                                  ),
                                  const SizedBox(height: 10),
                                ] else ...[
                                  if (_controller.stage > 0) ...[
                                    _buildOnboardingBanner(),
                                    const SizedBox(height: 8),
                                  ],
                                  _buildEnemyBar(s),
                                  const SizedBox(height: 8),
                                  _buildEnemyLanes(s),
                                  const SizedBox(height: 8),
                                  _buildCenterDivider(s),
                                  const SizedBox(height: 8),
                                  _buildPlayerLanes(s),
                                  if (s.config.allowTraps) ...[
                                    const SizedBox(height: 8),
                                    _buildPlayerTrapRow(s),
                                  ],
                                  const SizedBox(height: 10),
                                  _buildPlayerControlBar(s),
                                  const SizedBox(height: 10),
                                  _buildHandTray(s),
                                  if (_controller.statusMessage != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '⚠️ ${_controller.statusMessage!}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AlchemyTheme.alchemyGold,
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 10),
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
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Lobi',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.alchemyGold,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        _controller.stageMeta.badge,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tur ${s.turn}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  s.activeSide == PlayerSide.player
                      ? 'Senin Sıran • ⚡ ${s.apRemaining}/${s.config.apPerTurn} Hamle'
                      : '🧙‍♂️ Rakip Oynuyor...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          _TopMiniBtn(
            label: _controller.difficultyLabel,
            onTap: _controller.cycleDifficulty,
          ),
          const SizedBox(width: 6),
          _TopMiniBtn(
            label: '📖',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FusionCodexScreen(
                    discoveredFusions: _controller.discoveredFusions,
                  ),
                ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AlchemyTheme.alchemyGold.withAlpha(24),
        borderRadius: BorderRadius.circular(12),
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
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AlchemyTheme.alchemyGold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta.tipBody,
                  style: const TextStyle(fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => _controller.startStage(0),
            style: TextButton.styleFrom(
              foregroundColor: AlchemyTheme.alchemyGold,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Serbest →',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnemyBar(MatchState s) {
    return Container(
      key: _anchors.keyFor('enemy-lp'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          const Text('🧙‍♂️', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _controller.stageMeta.enemyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'El: ${s.enemy.hand.length} • Tuzak: ${s.enemy.trapCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AlchemyTheme.emberRed.withAlpha(40),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AlchemyTheme.emberRed),
            ),
            child: Text(
              '❤️ ${s.enemy.lp}/${s.enemy.maxLp}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFCA5A5),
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
                  height: 98,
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
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: highlight
                                    ? AlchemyTheme.emberRed
                                    : AlchemyTheme.stoneBorder,
                                width: highlight ? 2 : 1,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                highlight ? '💥 LP VUR!' : 'Şerit ${lane + 1}',
                                style: TextStyle(
                                  fontSize: 11.5,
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
          if (lane < 2) const SizedBox(width: 8),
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
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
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
                  height: 102,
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
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: highlight
                                    ? AlchemyTheme.venomEmerald
                                    : AlchemyTheme.stoneBorder,
                                width: highlight ? 2 : 1,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                highlight ? '+ İndir' : 'Şerit ${lane + 1}',
                                style: TextStyle(
                                  fontSize: 11.5,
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
                      width: 96,
                      height: 98,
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
          if (lane < 2) const SizedBox(width: 8),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: trap != null
                          ? AlchemyTheme.mysticPurple.withAlpha(45)
                          : (highlight
                                ? AlchemyTheme.mysticPurple.withAlpha(30)
                                : AlchemyTheme.stoneCard.withAlpha(110)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: trap != null || highlight
                            ? AlchemyTheme.mysticPurple
                            : AlchemyTheme.stoneBorder,
                        width: highlight ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          def != null ? def.icon : '🃏',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            def != null
                                ? '${def.trapName} (${def.trapBadge})'
                                : (highlight ? '+ Tuzak Kur' : 'Tuzak Yuvası'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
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
          if (slot == 0) const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _buildPlayerControlBar(MatchState s) {
    return Container(
      key: _anchors.keyFor('player-lp'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AlchemyTheme.venomEmerald.withAlpha(35),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AlchemyTheme.venomEmerald),
            ),
            child: Text(
              '❤️ ${s.player.lp}/${s.player.maxLp}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: Color(0xFF6EE7B7),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '⚡ ${s.apRemaining}/${s.config.apPerTurn}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: AlchemyTheme.alchemyGold,
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: _controller.canPlayerAct ? _controller.endTurn : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Turu Bitir ⏭️',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandTray(MatchState s) {
    if (s.player.hand.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Elinde kart kalmadı — Turu bitirip yeni kart çek.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AlchemyTheme.mutedAsh),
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
            if (i < s.player.hand.length - 1) const SizedBox(width: 8),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: won ? AlchemyTheme.alchemyGold : AlchemyTheme.emberRed,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(won ? '🏆' : '💥', style: const TextStyle(fontSize: 42)),
          const SizedBox(height: 8),
          Text(
            won
                ? (st > 0 ? 'MAÇ $st/3 TAMAMLANDI!' : 'ZAFER! RAKİBİ YENDİN!')
                : 'YENİLDİN!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            won
                ? 'Tur ${s.turn} • Kalan Can: ${s.player.lp} LP • Keşfedilen Füzyon: ${_controller.discoveredFusions.length}/21'
                : 'Boş şeritleri koruyup doğru anda füzyon ve tuzakla rövanş al!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AlchemyTheme.mutedAsh),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _controller.startStage(won ? nextStage : st),
              child: Text(
                won
                    ? (st == 1
                          ? 'Maç 2/3: Canlı Füzyon Aç ✨'
                          : (st == 2
                                ? 'Maç 3/3: Tuzaklar Aç 🃏'
                                : (st == 3
                                      ? 'Serbest Düelloya Geç ⚔️'
                                      : 'Yeni Düello ⚔️')))
                    : 'Tekrar Dene 🔄',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLogs() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard.withAlpha(150),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SON HAMLELER',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AlchemyTheme.mutedAsh,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          for (final log in _controller.logs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Text(
                log,
                style: const TextStyle(fontSize: 11.5),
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
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AlchemyTheme.obsidianBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AlchemyTheme.stoneBorder),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
