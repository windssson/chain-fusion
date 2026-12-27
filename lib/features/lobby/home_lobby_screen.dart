import 'package:flame/game.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/game_settings.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/alchemy_theme.dart';
import '../../core/data/fusions_catalog.dart';
import '../../services/progress_service.dart';
import '../../services/supabase_service.dart';
import '../../vfx/arena_vfx_game.dart';

/// Main Dark Fantasy Lobby screen routed via `GoRouter`.
class HomeLobbyScreen extends StatefulWidget {
  const HomeLobbyScreen({
    super.key,
    required this.settings,
    required this.progressController,
  });

  final GameSettings settings;
  final PlayerProgressController progressController;

  @override
  State<HomeLobbyScreen> createState() => _HomeLobbyScreenState();
}

class _HomeLobbyScreenState extends State<HomeLobbyScreen> {
  late final ArenaVfxGame _vfxGame;

  @override
  void initState() {
    super.initState();
    _vfxGame = ArenaVfxGame();
  }

  void _openDuel(int stage) {
    final p = widget.progressController.progress;
    context.push(
      AppRoutes.duel,
      extra: DuelRouteArgs(
        initialStage: stage,
        customPlayerDeck: stage == 0 ? p.activeDeck : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fusionCount = FusionsCatalog.all.length;

    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final p = widget.progressController.progress;

        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: GameWidget(game: _vfxGame),
                ),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 460.w),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(20.r),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => context.push(AppRoutes.profile),
                            borderRadius: BorderRadius.circular(14.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 9.h,
                              ),
                              decoration: BoxDecoration(
                                color: AlchemyTheme.stoneCard,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(
                                  color: AlchemyTheme.stoneBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    p.profile.avatarIcon,
                                    style: TextStyle(fontSize: 22.sp),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.profile.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.sp,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          '${p.leagueTier.icon} ${p.leagueTier.name} (${p.profile.elo}) • Sv.${p.profile.level}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5.sp,
                                            color: AlchemyTheme.mutedAsh,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AlchemyTheme.obsidianBg,
                                      borderRadius: BorderRadius.circular(8.r),
                                      border: Border.all(
                                        color: AlchemyTheme.alchemyGold
                                            .withAlpha(140),
                                      ),
                                    ),
                                    child: Text(
                                      'Profil →',
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w800,
                                        color: AlchemyTheme.alchemyGold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 14.h),
                          Text(
                            '⚔️ CHAIN FUSION',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                              color: AlchemyTheme.alchemyGold,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            '3 Şerit • Canlı Füzyon • Gizli Tuzak & Zincir',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              color: AlchemyTheme.mutedAsh,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 18.h),
                          FilledButton.icon(
                            onPressed: () => context.push(AppRoutes.tournament),
                            icon: const Icon(Icons.emoji_events_rounded),
                            label: const Text('🏆 Roguelike Turnuva (8 Maç)'),
                          ),
                          SizedBox(height: 9.h),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(AppRoutes.pvp),
                                  style: _secondaryBtnStyle(
                                    borderColor: AlchemyTheme.mysticPurple,
                                  ),
                                  icon: Icon(Icons.public_rounded, size: 18.sp),
                                  label: Text(
                                    '🌐 1v1 PvP',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(AppRoutes.puzzle),
                                  style: _secondaryBtnStyle(
                                    borderColor: AlchemyTheme.alchemyGold,
                                  ),
                                  icon: Icon(
                                    Icons.extension_rounded,
                                    size: 18.sp,
                                  ),
                                  label: Text(
                                    '🧩 Bulmaca',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 9.h),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push(AppRoutes.leaderboard),
                                  style: _secondaryBtnStyle(),
                                  icon: Icon(
                                    Icons.leaderboard_rounded,
                                    size: 18.sp,
                                  ),
                                  label: Text(
                                    '🏅 Liderlik',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push(AppRoutes.quests),
                                  style: _secondaryBtnStyle(
                                    borderColor:
                                        widget.progressController
                                                .unclaimedRewardsCount >
                                            0
                                        ? AlchemyTheme.venomEmerald
                                        : AlchemyTheme.stoneBorder,
                                  ),
                                  icon: Icon(
                                    Icons.card_giftcard_rounded,
                                    size: 18.sp,
                                  ),
                                  label: Text(
                                    widget.progressController
                                                .unclaimedRewardsCount >
                                            0
                                        ? '🎁 Ödüller (${widget.progressController.unclaimedRewardsCount})'
                                        : '🎁 Ödüller',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 9.h),
                          OutlinedButton.icon(
                            onPressed: () => _openDuel(1),
                            style: _secondaryBtnStyle(),
                            icon: const Icon(Icons.school_rounded),
                            label: Text(
                              '🎓 3 Mini Maç Başla (Öğretici)',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(height: 9.h),
                          OutlinedButton.icon(
                            onPressed: () => _openDuel(0),
                            style: _secondaryBtnStyle(),
                            icon: const Icon(Icons.bolt_rounded),
                            label: Text(
                              '⚔️ Serbest Düello (${p.activeDeck.length} Kart)',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(height: 9.h),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(AppRoutes.deck),
                                  style: _secondaryBtnStyle(),
                                  icon: Icon(Icons.style_rounded, size: 18.sp),
                                  label: Text(
                                    '🃏 Deste (${p.activeDeck.length}/${p.maxDeckSize})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(AppRoutes.codex),
                                  style: _secondaryBtnStyle(),
                                  icon: Icon(
                                    Icons.menu_book_rounded,
                                    size: 18.sp,
                                  ),
                                  label: Text(
                                    '📖 Kodeks (${p.discoveredFusions.length}/$fusionCount)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16.h),
                          Card(
                            child: Padding(
                              padding: EdgeInsets.all(14.r),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'OYUNCU & SİSTEM DURUMU',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w800,
                                      color: AlchemyTheme.alchemyGold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  _StatusRow(
                                    label: 'Altın & Kupa',
                                    value: '🪙 ${p.gold} • 🏆 ${p.tournamentsWon}',
                                  ),
                                  _StatusRow(
                                    label: 'Açık Kart / Deste Tavanı',
                                    value:
                                        '${p.totalOwnedCards()} Kart • Maks ${p.maxDeckSize}',
                                  ),
                                  _StatusRow(
                                    label: '1v1 Ranked PvP',
                                    value: widget.settings.pvpRankedEnabled
                                        ? 'AÇIK'
                                        : 'KAPALI (game_settings)',
                                  ),
                                  _StatusRow(
                                    label: 'Supabase',
                                    value: SupabaseService.isReady
                                        ? 'Bağlı'
                                        : 'Offline Mod',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  ButtonStyle _secondaryBtnStyle({Color borderColor = AlchemyTheme.stoneBorder}) {
    return OutlinedButton.styleFrom(
      foregroundColor: AlchemyTheme.parchmentText,
      side: BorderSide(color: borderColor, width: 1.4.r),
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.r),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: AlchemyTheme.mutedAsh,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
