import 'package:material_ui/material_ui.dart';

import '../../../app/theme/alchemy_theme.dart';
import '../../../core/data/elements_catalog.dart';
import '../../../core/engine/models/element_type.dart';
import '../../../core/engine/models/match_models.dart';

/// Drag payload for hand cards and board units.
class DuelDragData {
  const DuelDragData.hand(this.index) : isUnit = false;
  const DuelDragData.unit(this.index) : isUnit = true;

  final bool isUnit;
  final int index;
}

Color elementAccentColor(ElementType? type, {bool isFusion = false}) {
  if (isFusion) return AlchemyTheme.alchemyGold;
  return switch (type) {
    ElementType.fire => const Color(0xFFEF4444),
    ElementType.iron => const Color(0xFF94A3B8),
    ElementType.shadow => const Color(0xFFA855F7),
    ElementType.lightning => const Color(0xFFFACC15),
    ElementType.poison => const Color(0xFF22C55E),
    ElementType.light => const Color(0xFFFDE047),
    null => AlchemyTheme.stoneBorder,
  };
}

/// Dark Fantasy TCG card for a core element in the player's hand.
/// Displays unit stats AND the printed single-effect trap badge at the bottom.
class HandCardWidget extends StatelessWidget {
  const HandCardWidget({
    super.key,
    required this.element,
    required this.selected,
    required this.showTrapBadge,
    required this.onTap,
  });

  final ElementType element;
  final bool selected;
  final bool showTrapBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final def = ElementsCatalog.of(element);
    final accent = elementAccentColor(element);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 82,
        padding: const EdgeInsets.all(6),
        transform: Matrix4.translationValues(0, selected ? -6 : 0, 0),
        decoration: BoxDecoration(
          color: AlchemyTheme.stoneCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AlchemyTheme.alchemyGold : accent.withAlpha(180),
            width: selected ? 2.2 : 1.4,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: AlchemyTheme.alchemyGold.withAlpha(90),
                blurRadius: 12,
              ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              def.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AlchemyTheme.parchmentText,
              ),
            ),
            const SizedBox(height: 3),
            Text(def.icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatChip(label: '⚔️${def.atk}', color: AlchemyTheme.alchemyGold),
                _StatChip(label: '❤️${def.hp}', color: AlchemyTheme.venomEmerald),
              ],
            ),
            if (showTrapBadge) ...[
              const SizedBox(height: 5),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: AlchemyTheme.mysticPurple.withAlpha(45),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AlchemyTheme.mysticPurple.withAlpha(140),
                  ),
                ),
                child: Text(
                  '🃏 ${def.trapBadge}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE9D5FF),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dark Fantasy TCG unit card rendered inside one of the 3 front lanes.
class BoardUnitCard extends StatelessWidget {
  const BoardUnitCard({
    super.key,
    required this.unit,
    required this.isPlayer,
    required this.selected,
    required this.canAttack,
    required this.isHighlightTarget,
    required this.onTap,
  });

  final UnitInstance unit;
  final bool isPlayer;
  final bool selected;
  final bool canAttack;
  final bool isHighlightTarget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = elementAccentColor(
      unit.coreElement,
      isFusion: unit.isFusion,
    );

    final borderColor = selected
        ? AlchemyTheme.alchemyGold
        : (isHighlightTarget
              ? AlchemyTheme.venomEmerald
              : (canAttack
                    ? AlchemyTheme.alchemyGold.withAlpha(220)
                    : accent.withAlpha(180)));

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withAlpha(unit.isFusion ? 65 : 35),
              AlchemyTheme.stoneCard,
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: selected || isHighlightTarget || unit.isFusion ? 2.2 : 1.4,
          ),
          boxShadow: [
            if (unit.isFusion || selected)
              BoxShadow(
                color: borderColor.withAlpha(75),
                blurRadius: 10,
              ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    unit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: unit.isFusion
                          ? AlchemyTheme.alchemyGold
                          : AlchemyTheme.parchmentText,
                    ),
                  ),
                ),
                if (unit.isFusion)
                  const Text('✨', style: TextStyle(fontSize: 10)),
              ],
            ),
            Text(
              unit.icon,
              style: TextStyle(fontSize: unit.isFusion ? 26 : 22),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatChip(label: '⚔️${unit.atk}', color: AlchemyTheme.alchemyGold),
                _StatChip(
                  label: '❤️${unit.hp}',
                  color: unit.hp < unit.maxHp
                      ? AlchemyTheme.emberRed
                      : AlchemyTheme.venomEmerald,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: color,
      ),
    );
  }
}
