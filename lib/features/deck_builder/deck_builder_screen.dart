import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/elements_catalog.dart';
import '../../core/engine/models/element_type.dart';
import '../../core/engine/models/player_progress.dart';
import '../../services/progress_service.dart';

/// 12 -> 16 -> 20 Card Deck Builder & Element Unlock Shop scaled with ScreenUtil.
class DeckBuilderScreen extends StatefulWidget {
  const DeckBuilderScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<DeckBuilderScreen> createState() => _DeckBuilderScreenState();
}

class _DeckBuilderScreenState extends State<DeckBuilderScreen> {
  late Map<ElementType, int> _draftCounts;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _syncFromProgress();
  }

  void _syncFromProgress() {
    final deck = widget.progressController.progress.activeDeck;
    _draftCounts = {
      for (final el in ElementType.values)
        el: deck.where((e) => e == el).length,
    };
  }

  int get _totalSelected =>
      _draftCounts.values.fold<int>(0, (sum, c) => sum + c);

  List<ElementType> _buildCandidateList() => [
    for (final el in ElementType.values)
      for (var i = 0; i < (_draftCounts[el] ?? 0); i++) el,
  ];

  void _adjustCount(ElementType el, int delta) {
    final p = widget.progressController.progress;
    final cur = _draftCounts[el] ?? 0;
    final next = cur + delta;
    if (next < 0 || next > p.ownedCount(el)) return;
    if (delta > 0 && _totalSelected >= p.maxDeckSize) {
      setState(() {
        _feedback =
            'Deste tavanı ${p.maxDeckSize} kart (Turnuva Boss yenerek büyüt!).';
      });
      return;
    }
    setState(() {
      _draftCounts[el] = next;
      _feedback = null;
    });
  }

  void _saveDeck() {
    final err = widget.progressController.saveDeck(_buildCandidateList());
    setState(() {
      _feedback = err ?? '✅ Deste kaydedildi ($_totalSelected kart)!';
    });
  }

  void _buyFourthCopy(ElementType el) {
    final ok = widget.progressController.buyFourthCopy(el);
    setState(() {
      _feedback = ok
          ? '🎉 ${ElementsCatalog.of(el).name} 4. kopyası açıldı!'
          : 'Yetersiz altın (${PlayerProgress.fourthCopyPrice} 🪙 gerekli).';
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
              '🃏 Deste Kurucu',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
            ),
            actions: [
              Center(
                child: Container(
                  margin: EdgeInsets.only(right: 12.w),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AlchemyTheme.stoneCard,
                    borderRadius: BorderRadius.circular(99.r),
                    border: Border.all(color: AlchemyTheme.alchemyGold),
                  ),
                  child: Text(
                    '🪙 ${p.gold}',
                    style: TextStyle(
                      fontSize: 12.sp,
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
              child: Column(
                children: [
                  Container(
                    margin: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 6.h),
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: AlchemyTheme.stoneBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Seçili Deste: $_totalSelected / ${p.maxDeckSize} Kart',
                                style: TextStyle(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w900,
                                  color: _totalSelected >=
                                          PlayerProgress.minDeckSize
                                      ? AlchemyTheme.venomEmerald
                                      : AlchemyTheme.alchemyGold,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'Min ${PlayerProgress.minDeckSize} • Maks ${p.maxDeckSize} (Aynı element maks 4)',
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
                          onPressed: _saveDeck,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Kaydet ✓',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_feedback != null)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      child: Text(
                        _feedback!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                          color: AlchemyTheme.alchemyGold,
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.all(12.r),
                      itemCount: ElementType.values.length,
                      separatorBuilder: (_, _) => SizedBox(height: 8.h),
                      itemBuilder: (context, index) {
                        final el = ElementType.values[index];
                        final def = ElementsCatalog.of(el);
                        final owned = p.ownedCount(el);
                        final selected = _draftCounts[el] ?? 0;
                        final locked = owned == 0;
                        final canBuy4th = owned == 3;

                        return Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: AlchemyTheme.stoneCard,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: locked
                                  ? AlchemyTheme.stoneBorder
                                  : AlchemyTheme.alchemyGold.withAlpha(110),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                def.icon,
                                style: TextStyle(
                                  fontSize: 26.sp,
                                  color: locked ? Colors.grey : null,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6.w,
                                      runSpacing: 4.h,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '${def.name} (${def.atk}/${def.hp})',
                                          style: TextStyle(
                                            fontSize: 13.5.sp,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6.w,
                                            vertical: 1.5.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AlchemyTheme.mysticPurple
                                                .withAlpha(45),
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                          ),
                                          child: Text(
                                            '🃏 ${def.trapBadge}',
                                            style: TextStyle(
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFFE9D5FF),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 3.h),
                                    Text(
                                      locked
                                          ? (el == ElementType.poison
                                                ? '🔒 Turnuva Ara Boss’unu yenerek aç!'
                                                : '🔒 Turnuva Final Boss’unu yenerek aç!')
                                          : 'Sahip olunan: $owned/4 • ${def.trapDesc}',
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: AlchemyTheme.mutedAsh,
                                      ),
                                    ),
                                    if (canBuy4th) ...[
                                      SizedBox(height: 6.h),
                                      OutlinedButton(
                                        onPressed: () => _buyFourthCopy(el),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              AlchemyTheme.alchemyGold,
                                          side: const BorderSide(
                                            color: AlchemyTheme.alchemyGold,
                                          ),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10.w,
                                            vertical: 4.h,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          '+4. Kopya Al (${PlayerProgress.fourthCopyPrice} 🪙)',
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!locked) ...[
                                SizedBox(width: 8.w),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _QtyBtn(
                                      icon: Icons.remove_rounded,
                                      onTap: selected > 0
                                          ? () => _adjustCount(el, -1)
                                          : null,
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                      ),
                                      child: Text(
                                        '$selected',
                                        style: TextStyle(
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    _QtyBtn(
                                      icon: Icons.add_rounded,
                                      onTap: selected < owned
                                          ? () => _adjustCount(el, 1)
                                          : null,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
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

class _QtyBtn extends StatelessWidget {
  const _QtyBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        width: 28.w,
        height: 28.h,
        decoration: BoxDecoration(
          color: onTap != null
              ? AlchemyTheme.obsidianBg
              : AlchemyTheme.obsidianBg.withAlpha(80),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: onTap != null
                ? AlchemyTheme.alchemyGold
                : AlchemyTheme.stoneBorder,
          ),
        ),
        child: Icon(
          icon,
          size: 16.sp,
          color: onTap != null
              ? AlchemyTheme.alchemyGold
              : AlchemyTheme.mutedAsh,
        ),
      ),
    );
  }
}
