import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/elements_catalog.dart';
import '../../core/data/fusions_catalog.dart';
import '../../core/engine/models/element_type.dart';

/// Dark Fantasy Alchemy Fusion Codex showing all 21 recipes and discovery status.
class FusionCodexScreen extends StatelessWidget {
  const FusionCodexScreen({
    super.key,
    this.discoveredFusions = const {},
  });

  final Set<String> discoveredFusions;

  @override
  Widget build(BuildContext context) {
    final entries = FusionsCatalog.all.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '📖 Füzyon Kodeksi (${discoveredFusions.length}/${entries.length})',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 480.w),
          child: ListView.separated(
            padding: EdgeInsets.all(12.r),
            itemCount: entries.length,
            separatorBuilder: (_, _) => SizedBox(height: 8.h),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final f = entry.value;
              final parts = entry.key.split('+');
              final elA = ElementsCatalog.of(ElementType.fromId(parts[0]));
              final elB = ElementsCatalog.of(ElementType.fromId(parts[1]));
              final seen = discoveredFusions.contains(entry.key);

              return Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AlchemyTheme.stoneCard,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: seen
                        ? AlchemyTheme.alchemyGold.withAlpha(180)
                        : AlchemyTheme.stoneBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Text(f.icon, style: TextStyle(fontSize: 25.sp)),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${elA.icon}+${elB.icon} → ${f.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              if (seen) ...[
                                SizedBox(width: 6.w),
                                Text(
                                  '✓',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    color: AlchemyTheme.venomEmerald,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            f.desc,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: AlchemyTheme.mutedAsh,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.obsidianBg,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: AlchemyTheme.stoneBorder),
                      ),
                      child: Text(
                        '${f.atk}/${f.hp}',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w900,
                          color: AlchemyTheme.alchemyGold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
