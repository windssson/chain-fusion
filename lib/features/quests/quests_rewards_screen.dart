import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/engine/models/quests_and_rewards.dart';
import '../../services/progress_service.dart';

/// Daily Quests, 7-Day Login Streak Check-In, and League/Codex Milestone Rewards screen.
class QuestsRewardsScreen extends StatefulWidget {
  const QuestsRewardsScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<QuestsRewardsScreen> createState() => _QuestsRewardsScreenState();
}

class _QuestsRewardsScreenState extends State<QuestsRewardsScreen> {
  String? _notice;

  @override
  void initState() {
    super.initState();
    widget.progressController.ensureTodayQuests();
  }

  void _claimCheckIn() {
    final gold = widget.progressController.progress.loginStreak.nextRewardGold;
    if (widget.progressController.claimDailyCheckIn()) {
      setState(() => _notice = '🎉 Günlük giriş ödülü alındı: +$gold 🪙 & +15 XP!');
    }
  }

  void _claimQuest(DailyQuestItem q) {
    if (widget.progressController.claimDailyQuest(q.id)) {
      setState(
        () => _notice =
            '✅ "${q.title}" ödülü alındı: +${q.goldReward} 🪙 & +${q.xpReward} XP!',
      );
    }
  }

  void _claimBonusChest() {
    if (widget.progressController.claimDailyBonusChest()) {
      setState(
        () => _notice =
            '🎁 Günlük 3/3 Simya Sandığı açıldı: +${DailyQuestState.bonusChestGold} 🪙 & +${DailyQuestState.bonusChestXp} XP!',
      );
    }
  }

  void _claimMilestone(MilestoneRewardDef m) {
    if (widget.progressController.claimMilestone(m.id)) {
      setState(
        () => _notice =
            '🏆 "${m.title}" ödülü alındı: +${m.goldReward} 🪙 & +${m.xpReward} XP!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final p = widget.progressController.progress;
        final todayKey = widget.progressController.todayKey;
        final canCheckIn = p.loginStreak.canClaimToday(todayKey);
        final dq = p.dailyQuests;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '🎁 Görevler & Ödüller',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
            ),
            actions: [
              Center(
                child: Padding(
                  padding: EdgeInsets.only(right: 12.w),
                  child: Text(
                    '🪙 ${p.gold}',
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w900,
                      color: AlchemyTheme.alchemyGold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480.w),
              child: ListView(
                padding: EdgeInsets.all(14.r),
                children: [
                  if (_notice != null) ...[
                    Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.venomEmerald.withAlpha(25),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AlchemyTheme.venomEmerald),
                      ),
                      child: Text(
                        _notice!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                  ],

                  // 1. 7-Day Daily Check-In Strip
                  Container(
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: canCheckIn
                            ? AlchemyTheme.alchemyGold
                            : AlchemyTheme.stoneBorder,
                        width: canCheckIn ? 1.8.r : 1.r,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📅 7 GÜNLÜK GİRİŞ ÖDÜLLERİ',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w900,
                            color: AlchemyTheme.alchemyGold,
                            letterSpacing: 0.7,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Row(
                          children: [
                            for (var d = 0; d < 7; d++) ...[
                              Expanded(
                                child: _DayRewardPill(
                                  dayNum: d + 1,
                                  gold: LoginStreakState.dayGoldRewards[d],
                                  claimed: d < p.loginStreak.streakDay,
                                  isNext:
                                      canCheckIn &&
                                      d == p.loginStreak.nextRewardDayIndex,
                                ),
                              ),
                              if (d < 6) SizedBox(width: 4.w),
                            ],
                          ],
                        ),
                        SizedBox(height: 10.h),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: canCheckIn ? _claimCheckIn : null,
                            child: Text(
                              canCheckIn
                                  ? 'Gün ${p.loginStreak.nextRewardDayIndex + 1} Ödülünü Al (+${p.loginStreak.nextRewardGold} 🪙)'
                                  : 'Bugünkü Giriş Ödülü Alındı ✓',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16.h),
                  Text(
                    'GÜNLÜK GÖREVLER (${dq.completedCount}/3)',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AlchemyTheme.mutedAsh,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 8.h),

                  // 2. Daily Quests List
                  for (final q in dq.quests) ...[
                    _DailyQuestCard(
                      quest: q,
                      onClaim: q.isClaimable ? () => _claimQuest(q) : null,
                    ),
                    SizedBox(height: 8.h),
                  ],

                  // Daily 3/3 Bonus Chest
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: dq.isBonusChestClaimable
                          ? AlchemyTheme.mysticPurple.withAlpha(50)
                          : AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: dq.isBonusChestClaimable
                            ? AlchemyTheme.alchemyGold
                            : AlchemyTheme.mysticPurple.withAlpha(130),
                        width: dq.isBonusChestClaimable ? 1.8.r : 1.r,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text('🧰', style: TextStyle(fontSize: 26.sp)),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Günlük 3/3 Simya Sandığı',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '+${DailyQuestState.bonusChestGold} 🪙 & +${DailyQuestState.bonusChestXp} XP',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AlchemyTheme.mutedAsh,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        FilledButton(
                          onPressed: dq.isBonusChestClaimable
                              ? _claimBonusChest
                              : null,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 8.h,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            dq.bonusChestClaimed
                                ? 'Alındı ✓'
                                : (dq.isBonusChestClaimable
                                      ? 'Sandığı Aç'
                                      : '${dq.completedCount}/3'),
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 18.h),
                  Text(
                    'LİG & KODEKS KİLOMETRE TAŞI ÖDÜLLERİ',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AlchemyTheme.mutedAsh,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 8.h),

                  // 3. One-Time Milestones
                  for (final m in MilestonesCatalog.all) ...[
                    Builder(
                      builder: (_) {
                        final reached = m.isReached(p);
                        final claimed = p.claimedMilestones.contains(m.id);
                        return _MilestoneCard(
                          milestone: m,
                          reached: reached,
                          claimed: claimed,
                          onClaim: (reached && !claimed)
                              ? () => _claimMilestone(m)
                              : null,
                        );
                      },
                    ),
                    SizedBox(height: 8.h),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayRewardPill extends StatelessWidget {
  const _DayRewardPill({
    required this.dayNum,
    required this.gold,
    required this.claimed,
    required this.isNext,
  });

  final int dayNum;
  final int gold;
  final bool claimed;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final borderColor = isNext
        ? AlchemyTheme.alchemyGold
        : (claimed ? AlchemyTheme.venomEmerald : AlchemyTheme.stoneBorder);
    return Container(
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 2.w),
      decoration: BoxDecoration(
        color: isNext
            ? AlchemyTheme.alchemyGold.withAlpha(35)
            : AlchemyTheme.obsidianBg,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: borderColor, width: isNext ? 1.6.r : 1.r),
      ),
      child: Column(
        children: [
          Text(
            'G$dayNum',
            style: TextStyle(
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w800,
              color: AlchemyTheme.mutedAsh,
            ),
          ),
          SizedBox(height: 2.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              claimed ? '✓' : '$gold',
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w900,
                color: claimed
                    ? AlchemyTheme.venomEmerald
                    : AlchemyTheme.alchemyGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyQuestCard extends StatelessWidget {
  const _DailyQuestCard({required this.quest, required this.onClaim});

  final DailyQuestItem quest;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: quest.isClaimable
              ? AlchemyTheme.alchemyGold
              : AlchemyTheme.stoneBorder,
          width: quest.isClaimable ? 1.6.r : 1.r,
        ),
      ),
      child: Row(
        children: [
          Text(quest.icon, style: TextStyle(fontSize: 22.sp)),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quest.title,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99.r),
                  child: LinearProgressIndicator(
                    value: quest.ratio,
                    minHeight: 6.h,
                    backgroundColor: AlchemyTheme.obsidianBg,
                    color: quest.isCompleted
                        ? AlchemyTheme.venomEmerald
                        : AlchemyTheme.alchemyGold,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  '${quest.progress}/${quest.target} • +${quest.goldReward}🪙 +${quest.xpReward} XP',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          FilledButton(
            onPressed: onClaim,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              quest.claimed
                  ? 'Alındı ✓'
                  : (quest.isClaimable ? 'Ödülü Al' : 'Devam'),
              style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  const _MilestoneCard({
    required this.milestone,
    required this.reached,
    required this.claimed,
    required this.onClaim,
  });

  final MilestoneRewardDef milestone;
  final bool reached;
  final bool claimed;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: (reached && !claimed)
              ? AlchemyTheme.alchemyGold
              : AlchemyTheme.stoneBorder,
        ),
      ),
      child: Row(
        children: [
          Text(milestone.icon, style: TextStyle(fontSize: 22.sp)),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  milestone.title,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${milestone.desc} • +${milestone.goldReward}🪙',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          FilledButton(
            onPressed: onClaim,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              claimed ? 'Alındı ✓' : (reached ? 'Al' : '🔒'),
              style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}
