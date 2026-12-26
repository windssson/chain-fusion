/// The 6 core alchemy elements in Chain Fusion.
/// Starter players begin with the first 4 (12 cards: 4 × 3);
/// Poison and Light unlock via tournament progression (up to 20-card decks).
enum ElementType {
  fire,
  iron,
  shadow,
  lightning,
  poison,
  light;

  String get id => name;

  static ElementType fromId(String id) =>
      ElementType.values.firstWhere((e) => e.name == id);
}

/// Static definition of a core element card (unit stats + single trap effect).
class ElementDef {
  const ElementDef({
    required this.type,
    required this.name,
    required this.icon,
    required this.atk,
    required this.hp,
    required this.trapName,
    required this.trapBadge,
    required this.trapDesc,
    required this.isStarter,
  });

  final ElementType type;
  final String name;
  final String icon;
  final int atk;
  final int hp;
  final String trapName;
  final String trapBadge;
  final String trapDesc;
  final bool isStarter;
}
