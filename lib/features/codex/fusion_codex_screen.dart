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
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final f = entry.value;
              final parts = entry.key.split('+');
              final elA = ElementsCatalog.of(ElementType.fromId(parts[0]));
              final elB = ElementsCatalog.of(ElementType.fromId(parts[1]));
              final seen = discoveredFusions.contains(entry.key);

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AlchemyTheme.stoneCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: seen
                        ? AlchemyTheme.alchemyGold.withAlpha(180)
                        : AlchemyTheme.stoneBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Text(f.icon, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${elA.icon}+${elB.icon} → ${f.name}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (seen) ...[
                                const SizedBox(width: 6),
                                const Text(
                                  '✓',
                                  style: TextStyle(
                                    color: AlchemyTheme.venomEmerald,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            f.desc,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AlchemyTheme.mutedAsh,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.obsidianBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AlchemyTheme.stoneBorder),
                      ),
                      child: Text(
                        '${f.atk}/${f.hp}',
                        style: const TextStyle(
                          fontSize: 12,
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
