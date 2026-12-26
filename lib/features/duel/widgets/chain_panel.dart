import 'package:material_ui/material_ui.dart';

import '../../../app/theme/alchemy_theme.dart';
import '../../../core/data/elements_catalog.dart';
import '../../../core/engine/match_engine.dart';
import '../../../core/engine/models/element_type.dart';
import '../../../core/engine/models/match_models.dart';

/// Streamlined, zero-text-wall Visual VS Chain Panel:
/// 1) 1-line VS bar (Attacker -> Target / LP)
/// 2) Opened traps ONLY (compact 1-line strips)
/// 3) Short AÇ / Pas Geç controls
class ChainPanel extends StatelessWidget {
  const ChainPanel({
    super.key,
    required this.state,
    required this.onActivateTrap,
    required this.onPass,
  });

  final MatchState state;
  final void Function(int trapSlot) onActivateTrap;
  final VoidCallback onPass;

  @override
  Widget build(BuildContext context) {
    final chain = state.chain!;
    final attacker = state.sideOf(chain.attackerSide).units[chain.lane];
    final defender = chain.directLpAttack
        ? null
        : state.sideOf(chain.defenderSide).units[chain.lane];
    final isPlayerTurn = chain.waitingFor == PlayerSide.player;
    final traps = chain.links.length > 1
        ? chain.links.sublist(1)
        : const <ChainLink>[];
    final usable = isPlayerTurn
        ? MatchEngine.usableTrapIndices(state, PlayerSide.player)
        : const <int>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AlchemyTheme.alchemyGold, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              const Text(
                '⚔️ ÇARPIŞMA',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AlchemyTheme.obsidianBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Şerit ${chain.lane + 1}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isPlayerTurn
                      ? AlchemyTheme.alchemyGold
                      : AlchemyTheme.mysticPurple,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  isPlayerTurn ? 'SENİN KARARIN' : 'RAKİP DÜŞÜNÜYOR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isPlayerTurn ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 1-Line Visual VS Bar
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AlchemyTheme.obsidianBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AlchemyTheme.stoneBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _VsPill(
                    isPlayer: chain.attackerSide == PlayerSide.player,
                    icon: attacker?.icon ?? '⚔️',
                    name: attacker?.name ?? 'Saldırı',
                    stat: '⚔️${attacker?.atk ?? 0}',
                    statColor: AlchemyTheme.alchemyGold,
                    alignEnd: false,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '➔',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AlchemyTheme.alchemyGold,
                    ),
                  ),
                ),
                Expanded(
                  child: defender != null
                      ? _VsPill(
                          isPlayer: chain.defenderSide == PlayerSide.player,
                          icon: defender.icon,
                          name: defender.name,
                          stat: '❤️${defender.hp}',
                          statColor: AlchemyTheme.venomEmerald,
                          alignEnd: true,
                        )
                      : _VsPill(
                          isPlayer: chain.defenderSide == PlayerSide.player,
                          icon: '💥',
                          name: chain.defenderSide == PlayerSide.player
                              ? 'Senin LP'
                              : 'Rakip LP',
                          stat: '',
                          statColor: AlchemyTheme.emberRed,
                          alignEnd: true,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Opened Traps ONLY
          if (traps.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                isPlayerTurn
                    ? '🃏 Gizli tuzağını açabilir veya pas geçebilirsin.'
                    : '🧙‍♂️ Rakip gizli tuzağını açıp açmamaya karar veriyor...',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AlchemyTheme.mutedAsh,
                ),
              ),
            )
          else ...[
            if (traps.length >= 2)
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  '⬆️ Son açılan tuzak önce çalışır',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ),
            for (var i = 0; i < traps.length; i++) ...[
              _TrapLinkRow(
                link: traps[i],
                prevLink: chain.links[i],
              ),
              if (i < traps.length - 1) const SizedBox(height: 6),
            ],
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: AlchemyTheme.stoneBorder),
          const SizedBox(height: 10),

          // Crisp Controls
          if (!isPlayerTurn)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                '🧙‍♂️ Rakip hamlesini seçiyor...',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AlchemyTheme.mutedAsh),
              ),
            )
          else ...[
            for (final slot in usable) ...[
              _TrapActionButton(
                element: state.player.traps[slot]!.element,
                topLink: chain.links.last,
                onPressed: () => onActivateTrap(slot),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton(
              onPressed: onPass,
              style: OutlinedButton.styleFrom(
                foregroundColor: AlchemyTheme.parchmentText,
                side: const BorderSide(color: AlchemyTheme.stoneBorder),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Pas Geç',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _shortTrapSummary(ElementType el, ChainLink? targetLink) {
  return switch (el) {
    ElementType.shadow =>
      targetLink == null || targetLink.type == ChainLinkType.attack
          ? 'Saldırıyı iptal eder'
          : '${ElementsCatalog.of(targetLink.element!).icon} ${ElementsCatalog.of(targetLink.element!).trapName} tuzağını bozar!',
    ElementType.fire => 'Saldırana 3 hasar vurur',
    ElementType.iron => 'Hasarı 0 yapar (+2 HP)',
    ElementType.lightning => 'Saldırıyı durdurur + 2 LP',
    ElementType.poison => 'Hasarı yarılar + -2 ATK',
    ElementType.light => 'Hasarı geri yansıtır!',
  };
}

class _VsPill extends StatelessWidget {
  const _VsPill({
    required this.isPlayer,
    required this.icon,
    required this.name,
    required this.stat,
    required this.statColor,
    required this.alignEnd,
  });

  final bool isPlayer;
  final String icon;
  final String name;
  final String stat;
  final Color statColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final tint = isPlayer ? AlchemyTheme.venomEmerald : AlchemyTheme.emberRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withAlpha(25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tint.withAlpha(130)),
      ),
      child: Row(
        mainAxisAlignment: alignEnd
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
          if (stat.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(
              stat,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: statColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrapLinkRow extends StatelessWidget {
  const _TrapLinkRow({required this.link, required this.prevLink});

  final ChainLink link;
  final ChainLink prevLink;

  @override
  Widget build(BuildContext context) {
    final el = ElementsCatalog.of(link.element!);
    final isPlayer = link.owner == PlayerSide.player;
    final tint = isPlayer ? AlchemyTheme.venomEmerald : AlchemyTheme.emberRed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tint.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withAlpha(150), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  isPlayer ? 'SEN' : 'RAKİP',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(el.icon, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  el.trapName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            _shortTrapSummary(el.type, prevLink),
            style: const TextStyle(
              fontSize: 11.5,
              color: AlchemyTheme.mutedAsh,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrapActionButton extends StatelessWidget {
  const _TrapActionButton({
    required this.element,
    required this.topLink,
    required this.onPressed,
  });

  final ElementType element;
  final ChainLink topLink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final def = ElementsCatalog.of(element);
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AlchemyTheme.mysticPurple.withAlpha(45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AlchemyTheme.mysticPurple, width: 1.6),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${def.icon} ${def.trapName}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _shortTrapSummary(element, topLink),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AlchemyTheme.alchemyGold,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'AÇ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
