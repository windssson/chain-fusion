import '../engine/models/element_type.dart';

/// Passive/triggered abilities on the 21 Fusion monsters.
enum FusionAbility {
  thorns2,
  pierce,
  etbBurn2,
  etbBurn3,
  eotAoE1,
  rebirth,
  etbBreakTrap,
  firstStrike2,
  corrode,
  etbHeal2,
  etbHeal3,
  etbHeal4,
  direct,
  etbDrawWeaken,
  chainBoost,
  etbDebuff2,
  pierceHeal,
  eotHeal2,
}

class FusionDef {
  const FusionDef({
    required this.key,
    required this.name,
    required this.icon,
    required this.atk,
    required this.hp,
    required this.ability,
    required this.desc,
  });

  final String key;
  final String name;
  final String icon;
  final int atk;
  final int hp;
  final FusionAbility ability;
  final String desc;
}

/// Complete catalog of all 21 on-board Fusion combinations
/// (15 unique element pairs + 6 same-element Mega forms).
class FusionsCatalog {
  FusionsCatalog._();

  static String keyOf(ElementType a, ElementType b) {
    final pair = [a.id, b.id]..sort();
    return '${pair[0]}+${pair[1]}';
  }

  static FusionDef? lookup(ElementType a, ElementType b) => all[keyOf(a, b)];

  static const Map<String, FusionDef> all = {
    'fire+iron': FusionDef(
      key: 'fire+iron',
      name: 'Lav Golemi',
      icon: '🌋',
      atk: 6,
      hp: 8,
      ability: FusionAbility.thorns2,
      desc: 'Kendisine vurana 2 yanık geri vurur.',
    ),
    'fire+shadow': FusionDef(
      key: 'fire+shadow',
      name: 'Kül Suikastçısı',
      icon: '🥷',
      atk: 7,
      hp: 5,
      ability: FusionAbility.pierce,
      desc: 'Delici: Artan hasar rakip LP’ye geçer.',
    ),
    'fire+lightning': FusionDef(
      key: 'fire+lightning',
      name: 'Plazma Ejderi',
      icon: '🐉',
      atk: 8,
      hp: 5,
      ability: FusionAbility.etbBurn2,
      desc: 'İnişte rakibe 2 LP şok vurur.',
    ),
    'fire+poison': FusionDef(
      key: 'fire+poison',
      name: 'Veba Ejderi',
      icon: '☣️',
      atk: 6,
      hp: 7,
      ability: FusionAbility.eotAoE1,
      desc: 'Tur sonunda tüm rakip birimlere 1 vurur.',
    ),
    'fire+light': FusionDef(
      key: 'fire+light',
      name: 'Anka Kuşu',
      icon: '🦅',
      atk: 6,
      hp: 6,
      ability: FusionAbility.rebirth,
      desc: 'İlk kez yok olunca 3/3 olarak doğar.',
    ),
    'iron+shadow': FusionDef(
      key: 'iron+shadow',
      name: 'Demir Hayalet',
      icon: '👻',
      atk: 5,
      hp: 8,
      ability: FusionAbility.etbBreakTrap,
      desc: 'İnişte rakibin 1 kapalı tuzağını kırar.',
    ),
    'iron+lightning': FusionDef(
      key: 'iron+lightning',
      name: 'Fırtına Kalesi',
      icon: '⛈️',
      atk: 6,
      hp: 7,
      ability: FusionAbility.firstStrike2,
      desc: 'Saldırıda karşı hasardan önce 2 vurur.',
    ),
    'iron+poison': FusionDef(
      key: 'iron+poison',
      name: 'Asit Zırhlı',
      icon: '🪲',
      atk: 5,
      hp: 9,
      ability: FusionAbility.corrode,
      desc: 'Kendisine vuran rakip kalıcı -2 ATK alır.',
    ),
    'iron+light': FusionDef(
      key: 'iron+light',
      name: 'Kutsal Şövalye',
      icon: '⚔️',
      atk: 5,
      hp: 9,
      ability: FusionAbility.etbHeal3,
      desc: 'İnişte sana +3 LP iyileştirme verir.',
    ),
    'lightning+shadow': FusionDef(
      key: 'lightning+shadow',
      name: 'Fırtına Suikastçısı',
      icon: '⚡',
      atk: 6,
      hp: 4,
      ability: FusionAbility.direct,
      desc: 'Şerit dolu olsa bile direkt LP’ye vurur.',
    ),
    'poison+shadow': FusionDef(
      key: 'poison+shadow',
      name: 'Karanlık Simyacı',
      icon: '🧙',
      atk: 5,
      hp: 6,
      ability: FusionAbility.etbDrawWeaken,
      desc: 'İnişte +1 kart çek, bir rakibe 2 vur.',
    ),
    'light+shadow': FusionDef(
      key: 'light+shadow',
      name: 'Alacakaranlık',
      icon: '🌓',
      atk: 6,
      hp: 6,
      ability: FusionAbility.chainBoost,
      desc: 'Saldırıda tuzak açılırsa +2 ATK kazanır.',
    ),
    'lightning+poison': FusionDef(
      key: 'lightning+poison',
      name: 'Biyo-Şok',
      icon: '🧬',
      atk: 7,
      hp: 5,
      ability: FusionAbility.etbDebuff2,
      desc: 'İnişte en güçlü rakibe -2 ATK verir.',
    ),
    'light+lightning': FusionDef(
      key: 'light+lightning',
      name: 'Güneş Mızrağı',
      icon: '☀️',
      atk: 7,
      hp: 6,
      ability: FusionAbility.pierceHeal,
      desc: 'Delici hasar + saldırıda sana +1 LP.',
    ),
    'light+poison': FusionDef(
      key: 'light+poison',
      name: 'Yaşam İksircisi',
      icon: '🧪',
      atk: 5,
      hp: 8,
      ability: FusionAbility.eotHeal2,
      desc: 'Her tur sonunda sana +2 LP verir.',
    ),
    'fire+fire': FusionDef(
      key: 'fire+fire',
      name: 'Cehennem Devi',
      icon: '👹',
      atk: 8,
      hp: 6,
      ability: FusionAbility.pierce,
      desc: 'Mega Ateş • Delici hasar.',
    ),
    'iron+iron': FusionDef(
      key: 'iron+iron',
      name: 'Titanyum Kale',
      icon: '🏰',
      atk: 4,
      hp: 11,
      ability: FusionAbility.etbHeal2,
      desc: 'Mega Demir • İnişte +2 LP.',
    ),
    'shadow+shadow': FusionDef(
      key: 'shadow+shadow',
      name: 'Gölge Lordu',
      icon: '👁️',
      atk: 7,
      hp: 5,
      ability: FusionAbility.etbBreakTrap,
      desc: 'Mega Gölge • İnişte 1 rakip tuzağı kırar.',
    ),
    'lightning+lightning': FusionDef(
      key: 'lightning+lightning',
      name: 'Gök Gürültüsü',
      icon: '🌩️',
      atk: 8,
      hp: 4,
      ability: FusionAbility.etbBurn3,
      desc: 'Mega Yıldırım • İnişte 3 LP vurur.',
    ),
    'poison+poison': FusionDef(
      key: 'poison+poison',
      name: 'Toksik Hidra',
      icon: '🐍',
      atk: 6,
      hp: 8,
      ability: FusionAbility.eotAoE1,
      desc: 'Mega Zehir • Tur sonu rakiplere 1 vurur.',
    ),
    'light+light': FusionDef(
      key: 'light+light',
      name: 'Başmelek',
      icon: '👼',
      atk: 6,
      hp: 8,
      ability: FusionAbility.etbHeal4,
      desc: 'Mega Işık • İnişte +4 LP verir.',
    ),
  };
}
