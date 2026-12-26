import 'dart:math';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/relics_catalog.dart';
import '../../core/engine/models/match_models.dart';
import '../../core/engine/modifiers/rule_modifier.dart';
import '../../services/progress_service.dart';
import '../duel/duel_screen.dart';

/// 8-Match Roguelike Tournament ladder with Relic draft rewards and 2 Bosses:
/// - Round 4 Mid-Boss (`☣️ Veba Efendisi`): unlocks Poison + 16-card deck cap
/// - Round 8 Final Boss (`👼 Işık Başmeleği`): unlocks Light + 20-card deck cap
class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  final Random _rng = Random();
  int _currentRound = 1; // 1..8
  final List<RelicDef> _collectedRelics = [];
  List<RelicDef>? _pendingRelicChoices;
  String? _bannerNotice;
  bool _runCompleted = false;

  int get _playerMaxLp =>
      20 +
      _collectedRelics.fold<int>(0, (sum, r) => sum + r.playerBonusLp);

  Future<void> _launchCurrentEncounter() async {
    final encounter = TournamentCatalog.encounters[_currentRound - 1];
    final progress = widget.progressController.progress;
    final modifiers = <RuleModifier>[
      ..._collectedRelics,
      if (encounter.bossModifier != null) encounter.bossModifier!,
    ];

    final winner = await Navigator.of(context).push<MatchWinner>(
      MaterialPageRoute<MatchWinner>(
        builder: (_) => DuelScreen(
          initialStage: 0,
          initialDifficulty: encounter.difficulty,
          sharedDiscoveredFusions: Set<String>.from(progress.discoveredFusions),
          customPlayerDeck: progress.activeDeck,
          customEnemyDeck: encounter.enemyDeck,
          customBadge: 'Turnuva ${encounter.round}/8',
          customEnemyName: '${encounter.icon} ${encounter.enemyName}',
          customRuleBanner: encounter.specialRuleDesc,
          customConfig: MatchConfig(
            playerStartingLp: _playerMaxLp,
            enemyStartingLp: encounter.enemyLp,
            allowFusion: true,
            allowTraps: true,
          ),
          modifiers: modifiers,
          onFusionsDiscovered: widget.progressController.addDiscoveredFusions,
        ),
      ),
    );

    if (!mounted || winner == null) return;

    if (winner != MatchWinner.player) {
      setState(() {
        _bannerNotice =
            '💥 ${encounter.enemyName} seni durdurdu! Yeni turnuvaya başlayabilir veya tekrar deneyebilirsin.';
      });
      return;
    }

    // Handle Victory Rewards
    if (encounter.isMidBoss) {
      widget.progressController.claimMidBossReward(
        bonusGold: encounter.goldReward,
      );
      _bannerNotice =
          '🎉 ARA BOSS YENİLDİ! +${encounter.goldReward} 🪙 • 🧪 Zehir (3 kart) ve 16 kartlık deste açıldı!';
    } else if (encounter.isFinalBoss) {
      widget.progressController.claimFinalBossReward(
        bonusGold: encounter.goldReward,
      );
      setState(() {
        _runCompleted = true;
        _pendingRelicChoices = null;
        _bannerNotice =
            '🏆 TURNUVA ŞAMPİYONU! +${encounter.goldReward} 🪙 • ✨ Işık (3 kart) ve 20 kartlık deste açıldı!';
      });
      return;
    } else {
      widget.progressController.addGold(encounter.goldReward);
      _bannerNotice =
          '✅ Tur ${encounter.round} kazanıldı! +${encounter.goldReward} 🪙 kazandın — 1 Yadigar seç!';
    }

    // Offer 3 unowned Relics to pick 1 from before advancing round
    final available = RelicsCatalog.all
        .where((r) => !_collectedRelics.any((c) => c.id == r.id))
        .toList()
      ..shuffle(_rng);

    setState(() {
      if (available.isEmpty) {
        _currentRound++;
      } else {
        _pendingRelicChoices = available.take(3).toList();
      }
    });
  }

  void _pickRelic(RelicDef relic) {
    setState(() {
      _collectedRelics.add(relic);
      _pendingRelicChoices = null;
      _currentRound++;
      _bannerNotice = '${relic.icon} ${relic.name} eklendi! Tur $_currentRound hazır.';
    });
  }

  void _restartRun() {
    setState(() {
      _currentRound = 1;
      _collectedRelics.clear();
      _pendingRelicChoices = null;
      _runCompleted = false;
      _bannerNotice = 'Yeni 8 maçlık Roguelike Turnuva başladı!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final p = widget.progressController.progress;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '🏆 Roguelike Turnuva',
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
                padding: EdgeInsets.all(12.r),
                children: [
                  // Run Summary Card
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: AlchemyTheme.alchemyGold.withAlpha(150),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 4.h,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _runCompleted
                                  ? '🏆 Turnuva Tamamlandı!'
                                  : 'Aktif Aşama: Tur $_currentRound / 8',
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w900,
                                color: AlchemyTheme.alchemyGold,
                              ),
                            ),
                            Text(
                              '❤️ $_playerMaxLp LP • 🃏 ${p.activeDeck.length} Kart',
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6.h),
                        if (_collectedRelics.isEmpty)
                          Text(
                            'Aktif Yadigar: Henüz yok (Maç kazandıkça seç)',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AlchemyTheme.mutedAsh,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 6.w,
                            runSpacing: 6.h,
                            children: [
                              for (final r in _collectedRelics)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 3.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AlchemyTheme.mysticPurple.withAlpha(
                                      45,
                                    ),
                                    borderRadius: BorderRadius.circular(8.r),
                                    border: Border.all(
                                      color: AlchemyTheme.mysticPurple,
                                    ),
                                  ),
                                  child: Text(
                                    '${r.icon} ${r.name}',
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

                  if (_bannerNotice != null) ...[
                    SizedBox(height: 10.h),
                    Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.venomEmerald.withAlpha(25),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AlchemyTheme.venomEmerald),
                      ),
                      child: Text(
                        _bannerNotice!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],

                  // Relic Draft Picker (shown after winning a round)
                  if (_pendingRelicChoices != null) ...[
                    SizedBox(height: 12.h),
                    Text(
                      '✨ BİR YADİGAR SEÇ',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w900,
                        color: AlchemyTheme.alchemyGold,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    for (final relic in _pendingRelicChoices!) ...[
                      InkWell(
                        onTap: () => _pickRelic(relic),
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: AlchemyTheme.stoneCard,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: AlchemyTheme.alchemyGold,
                              width: 1.5.r,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                relic.icon,
                                style: TextStyle(fontSize: 24.sp),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      relic.name,
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      relic.desc,
                                      style: TextStyle(
                                        fontSize: 11.5.sp,
                                        color: AlchemyTheme.mutedAsh,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 22.sp,
                                color: AlchemyTheme.alchemyGold,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                    ],
                  ] else if (_runCompleted) ...[
                    SizedBox(height: 12.h),
                    FilledButton.icon(
                      onPressed: _restartRun,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Yeni Turnuva Başlat 🏆'),
                    ),
                  ] else ...[
                    SizedBox(height: 12.h),
                    FilledButton.icon(
                      onPressed: _launchCurrentEncounter,
                      icon: const Icon(Icons.sports_kabaddi_rounded),
                      label: Text(
                        'Tur $_currentRound Maçına Gir ⚔️',
                      ),
                    ),
                  ],

                  SizedBox(height: 16.h),
                  Text(
                    '8 MAÇLIK TURNUVA HARİTASI',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AlchemyTheme.mutedAsh,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  for (final enc in TournamentCatalog.encounters) ...[
                    _EncounterRow(
                      encounter: enc,
                      isDone: _runCompleted || enc.round < _currentRound,
                      isCurrent: !_runCompleted && enc.round == _currentRound,
                    ),
                    SizedBox(height: 6.h),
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

class _EncounterRow extends StatelessWidget {
  const _EncounterRow({
    required this.encounter,
    required this.isDone,
    required this.isCurrent,
  });

  final TournamentEncounter encounter;
  final bool isDone;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final isBoss = encounter.isMidBoss || encounter.isFinalBoss;
    final borderColor = isCurrent
        ? AlchemyTheme.alchemyGold
        : (isDone
              ? AlchemyTheme.venomEmerald.withAlpha(140)
              : (isBoss
                    ? AlchemyTheme.mysticPurple.withAlpha(160)
                    : AlchemyTheme.stoneBorder));

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: isCurrent
            ? AlchemyTheme.alchemyGold.withAlpha(24)
            : AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: borderColor, width: isCurrent ? 1.8.r : 1.r),
      ),
      child: Row(
        children: [
          Text(
            isDone ? '✅' : encounter.icon,
            style: TextStyle(fontSize: 20.sp),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${encounter.round}. ${encounter.enemyName}',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w900,
                    color: isBoss
                        ? AlchemyTheme.alchemyGold
                        : AlchemyTheme.parchmentText,
                  ),
                ),
                if (encounter.specialRuleDesc != null) ...[
                  SizedBox(height: 2.h),
                  Text(
                    encounter.specialRuleDesc!,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: AlchemyTheme.mutedAsh,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            '❤️${encounter.enemyLp} • +${encounter.goldReward}🪙',
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              color: AlchemyTheme.mutedAsh,
            ),
          ),
        ],
      ),
    );
  }
}
