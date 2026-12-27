import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/leagues_catalog.dart';
import '../../services/leaderboard_service.dart';
import '../../services/progress_service.dart';

/// Dark Fantasy League & Global/Tier Leaderboard screen scaled with ScreenUtil.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _onlyCurrentLeague = false;
  bool _showAllTiers = false;
  late Future<LeaderboardSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = LeaderboardService.fetch(
      currentProgress: widget.progressController.progress,
      onlyCurrentLeague: _onlyCurrentLeague,
    );
  }

  void _setFilter(bool onlyLeague) {
    if (_onlyCurrentLeague == onlyLeague) return;
    setState(() {
      _onlyCurrentLeague = onlyLeague;
      _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final p = widget.progressController.progress;
        final tier = p.leagueTier;
        final nextTier = LeagueSystem.nextTierForElo(p.profile.elo);
        final progressRatio = LeagueSystem.progressToNextTier(p.profile.elo);
        final tierColor = Color(tier.accentHex);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '🏅 Ligler & Liderlik',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480.w),
              child: ListView(
                padding: EdgeInsets.all(14.r),
                children: [
                  // 1. Player Current League Card
                  Container(
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: tierColor, width: 1.8.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(tier.icon, style: TextStyle(fontSize: 32.sp)),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    LeaderboardService.defaultSeasonTitle,
                                    style: TextStyle(
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: AlchemyTheme.mutedAsh,
                                    ),
                                  ),
                                  Text(
                                    tier.name,
                                    style: TextStyle(
                                      fontSize: 17.sp,
                                      fontWeight: FontWeight.w900,
                                      color: tierColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: AlchemyTheme.obsidianBg,
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(color: tierColor),
                              ),
                              child: Text(
                                '${p.profile.elo} ELO',
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w900,
                                  color: tierColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99.r),
                          child: LinearProgressIndicator(
                            value: progressRatio,
                            minHeight: 7.h,
                            backgroundColor: AlchemyTheme.obsidianBg,
                            color: tierColor,
                          ),
                        ),
                        SizedBox(height: 5.h),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                nextTier != null
                                    ? 'Sonraki Lig: ${nextTier.icon} ${nextTier.name} (${nextTier.minElo - p.profile.elo} ELO kaldı)'
                                    : '👑 En yüksek lige ulaştın!',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AlchemyTheme.mutedAsh,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(
                                () => _showAllTiers = !_showAllTiers,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AlchemyTheme.alchemyGold,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 2.h,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                _showAllTiers ? 'Gizle ▲' : '7 Lig ▼',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Optional Expandable 7-League Tiers Table
                  if (_showAllTiers) ...[
                    SizedBox(height: 10.h),
                    Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.stoneCard,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: AlchemyTheme.stoneBorder),
                      ),
                      child: Column(
                        children: [
                          for (final t in LeagueSystem.tiers)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 4.h),
                              child: Row(
                                children: [
                                  Text(t.icon, style: TextStyle(fontSize: 16.sp)),
                                  SizedBox(width: 8.w),
                                  Expanded(
                                    child: Text(
                                      t.name,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: t.id == tier.id
                                            ? FontWeight.w900
                                            : FontWeight.w600,
                                        color: Color(t.accentHex),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    t.maxElo != null
                                        ? '${t.minElo}–${t.maxElo}'
                                        : '${t.minElo}+',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: AlchemyTheme.mutedAsh,
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Text(
                                    '+${t.seasonGoldReward}🪙',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w800,
                                      color: AlchemyTheme.alchemyGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  SizedBox(height: 12.h),

                  // 2. Global vs My League Filter Tabs
                  Row(
                    children: [
                      Expanded(
                        child: _FilterChipBtn(
                          label: '🌍 Genel Sıralama',
                          active: !_onlyCurrentLeague,
                          onTap: () => _setFilter(false),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _FilterChipBtn(
                          label: '${tier.icon} Kendi Ligim',
                          active: _onlyCurrentLeague,
                          onTap: () => _setFilter(true),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),

                  // 3. Leaderboard Entries
                  FutureBuilder<LeaderboardSnapshot>(
                    future: _future,
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return Padding(
                          padding: EdgeInsets.all(24.r),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final data = snap.data!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            data.isLiveCloud
                                ? '🟢 Canlı Supabase Liderlik Tablosu'
                                : '🟡 Offline Lig Simülasyonu (Supabase bağlanınca canlı olur)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              color: AlchemyTheme.mutedAsh,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          for (final entry in data.entries) ...[
                            _LeaderboardRow(entry: entry),
                            SizedBox(height: 6.h),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  const _FilterChipBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: active
              ? AlchemyTheme.alchemyGold.withAlpha(35)
              : AlchemyTheme.stoneCard,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: active ? AlchemyTheme.alchemyGold : AlchemyTheme.stoneBorder,
            width: active ? 1.6.r : 1.r,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w800,
            color: active
                ? AlchemyTheme.alchemyGold
                : AlchemyTheme.parchmentText,
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final rankBadge = switch (entry.rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '#${entry.rank}',
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: entry.isCurrentUser
            ? AlchemyTheme.alchemyGold.withAlpha(28)
            : AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: entry.isCurrentUser
              ? AlchemyTheme.alchemyGold
              : AlchemyTheme.stoneBorder,
          width: entry.isCurrentUser ? 1.8.r : 1.r,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30.w,
            child: Text(
              rankBadge,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: entry.rank <= 3 ? 17.sp : 12.5.sp,
                fontWeight: FontWeight.w900,
                color: AlchemyTheme.alchemyGold,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Text(entry.avatarIcon, style: TextStyle(fontSize: 20.sp)),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (entry.isCurrentUser) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 5.w,
                          vertical: 1.h,
                        ),
                        decoration: BoxDecoration(
                          color: AlchemyTheme.alchemyGold,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text(
                          'SEN',
                          style: TextStyle(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${entry.tier.icon} ${entry.tier.name} • ${entry.wins}G ${entry.losses}M',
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
          SizedBox(width: 8.w),
          Text(
            '${entry.elo}',
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w900,
              color: Color(entry.tier.accentHex),
            ),
          ),
        ],
      ),
    );
  }
}
