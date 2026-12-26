import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/alchemy_theme.dart';
import '../../core/data/daily_puzzles_catalog.dart';
import '../../core/engine/models/match_models.dart';
import '../../services/progress_service.dart';

/// Daily 1-Turn Lethal Puzzle hub scaled with ScreenUtil and routed via GoRouter.
class DailyPuzzleScreen extends StatefulWidget {
  const DailyPuzzleScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<DailyPuzzleScreen> createState() => _DailyPuzzleScreenState();
}

class _DailyPuzzleScreenState extends State<DailyPuzzleScreen> {
  final Set<String> _solvedIds = <String>{};
  String? _notice;

  Future<void> _playPuzzle(DailyPuzzleDef puzzle) async {
    final winner = await context.push<MatchWinner>(
      AppRoutes.duel,
      extra: DuelRouteArgs(
        initialStage: 0,
        initialDifficulty: AiDifficulty.hard,
        customInitialState: puzzle.buildState(),
        customBadge: 'Bulmaca',
        customEnemyName: puzzle.title,
        customRuleBanner: '🎯 1 Turda Bitir! İpucu: ${puzzle.hint}',
        returnResultOnFinish: true,
      ),
    );

    if (!mounted || winner == null) return;

    if (winner == MatchWinner.player) {
      final firstSolve = _solvedIds.add(puzzle.id);
      if (firstSolve) {
        widget.progressController.addGold(puzzle.goldReward);
      }
      setState(() {
        _notice = firstSolve
            ? '🎉 "${puzzle.title}" çözüldü! +${puzzle.goldReward} 🪙 kazandın!'
            : '✅ "${puzzle.title}" tekrar çözüldü!';
      });
    } else {
      setState(() {
        _notice = '💡 İpucu: ${puzzle.hint}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayPuzzle = DailyPuzzlesCatalog.forDate(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '🧩 Günlük 1 Tur Bulmacası',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 480.w),
          child: ListView(
            padding: EdgeInsets.all(12.r),
            children: [
              // Featured Today's Puzzle
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: AlchemyTheme.stoneCard,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: AlchemyTheme.alchemyGold,
                    width: 1.8.r,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⭐ GÜNÜN ÖNE ÇIKAN BULMACASI',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w900,
                        color: AlchemyTheme.alchemyGold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      todayPuzzle.title,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Hedef: ${todayPuzzle.parMoves} hamlede tek turda kazan • Ödül: +${todayPuzzle.goldReward} 🪙',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AlchemyTheme.mutedAsh,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _playPuzzle(todayPuzzle),
                        child: const Text('Günün Bulmacasını Çöz 🧩'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_notice != null) ...[
                SizedBox(height: 10.h),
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
              ],
              SizedBox(height: 16.h),
              Text(
                'TÜM BULMACALAR (${_solvedIds.length}/${DailyPuzzlesCatalog.all.length})',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w800,
                  color: AlchemyTheme.mutedAsh,
                  letterSpacing: 0.8,
                ),
              ),
              SizedBox(height: 8.h),
              for (final puzzle in DailyPuzzlesCatalog.all) ...[
                InkWell(
                  onTap: () => _playPuzzle(puzzle),
                  borderRadius: BorderRadius.circular(12.r),
                  child: Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: _solvedIds.contains(puzzle.id)
                            ? AlchemyTheme.venomEmerald
                            : AlchemyTheme.stoneBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _solvedIds.contains(puzzle.id) ? '✅' : '🧩',
                          style: TextStyle(fontSize: 20.sp),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                puzzle.title,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                puzzle.hint,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AlchemyTheme.mutedAsh,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '+${puzzle.goldReward}🪙',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w900,
                            color: AlchemyTheme.alchemyGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
