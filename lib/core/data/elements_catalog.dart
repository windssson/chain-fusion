import '../engine/models/element_type.dart';

/// Canonical catalog of all 6 core alchemy elements and starter deck pool.
class ElementsCatalog {
  ElementsCatalog._();

  static const Map<ElementType, ElementDef> all = {
    ElementType.fire: ElementDef(
      type: ElementType.fire,
      name: 'Ateş',
      icon: '🔥',
      atk: 4,
      hp: 3,
      trapName: 'Ateş Tuzağı',
      trapBadge: '3 Hasar',
      trapDesc: 'Saldıran birime 3 hasar vurur.',
      isStarter: true,
    ),
    ElementType.iron: ElementDef(
      type: ElementType.iron,
      name: 'Demir',
      icon: '🛡️',
      atk: 2,
      hp: 5,
      trapName: 'Çelik Duvar',
      trapBadge: 'Hasar 0',
      trapDesc: 'Saldırı hasarını 0 yapar; savunan varsa +2 HP kazanır.',
      isStarter: true,
    ),
    ElementType.shadow: ElementDef(
      type: ElementType.shadow,
      name: 'Gölge',
      icon: '🌑',
      atk: 3,
      hp: 3,
      trapName: 'Gölge İptali',
      trapBadge: 'İPTAL ET',
      trapDesc: 'Rakibin bir önceki hamlesini (saldırıyı veya tuzağı) iptal eder.',
      isStarter: true,
    ),
    ElementType.lightning: ElementDef(
      type: ElementType.lightning,
      name: 'Yıldırım',
      icon: '⚡',
      atk: 4,
      hp: 2,
      trapName: 'Şok Kesintisi',
      trapBadge: 'Durdur+2',
      trapDesc: 'Saldırıyı durdurur ve rakibe 2 LP direkt hasar vurur.',
      isStarter: true,
    ),
    ElementType.poison: ElementDef(
      type: ElementType.poison,
      name: 'Zehir',
      icon: '🧪',
      atk: 3,
      hp: 4,
      trapName: 'Asit Sisi',
      trapBadge: '÷2 & -2',
      trapDesc: 'Saldırıyı yarıya düşürür ve saldırana kalıcı -2 ATK verir.',
      isStarter: false,
    ),
    ElementType.light: ElementDef(
      type: ElementType.light,
      name: 'Işık',
      icon: '✨',
      atk: 2,
      hp: 4,
      trapName: 'Işık Aynası',
      trapBadge: 'YANSIT!',
      trapDesc: 'Saldırıyı engeller ve hasarını rakibin LP’sine geri yansıtır.',
      isStarter: false,
    ),
  };

  /// New players start with 12 cards (4 starter elements × 3 copies).
  static const List<ElementType> starterElements = [
    ElementType.fire,
    ElementType.iron,
    ElementType.shadow,
    ElementType.lightning,
  ];

  static List<ElementType> buildStarterDeck() => [
    for (var i = 0; i < 3; i++) ...starterElements,
  ];

  static ElementDef of(ElementType type) => all[type]!;
}
