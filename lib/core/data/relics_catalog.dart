import '../engine/models/element_type.dart';
import '../engine/models/match_models.dart';
import '../engine/modifiers/rule_modifier.dart';

/// Passive Roguelike Relic that hooks directly into `MatchEngine` via `RuleModifier`.
class RelicDef extends RuleModifier {
  const RelicDef({
    required this.id,
    required this.name,
    required this.icon,
    required this.desc,
    this.playerBonusLp = 0,
    this.postMatchHeal = 0,
    this.allAttackBonus = 0,
    this.fusionAttackBonus = 0,
    this.extraApOnTurn,
  });

  @override
  final String id;
  final String name;
  final String icon;
  final String desc;
  final int playerBonusLp;
  final int postMatchHeal;
  final int allAttackBonus;
  final int fusionAttackBonus;
  final int? extraApOnTurn;

  @override
  int modifyTurnAp(PlayerSide side, int turn, int baseAp) {
    if (side == PlayerSide.player && extraApOnTurn == turn) {
      return baseAp + 1;
    }
    return baseAp;
  }

  @override
  int modifyAttackDamage(
    PlayerSide attackerSide,
    UnitInstance attacker,
    int baseDamage,
  ) {
    if (attackerSide != PlayerSide.player) return baseDamage;
    var dmg = baseDamage + allAttackBonus;
    if (attacker.isFusion) dmg += fusionAttackBonus;
    return dmg;
  }
}

/// Boss-only rule modifier for Tournament Boss encounters.
class BossPowerModifier extends RuleModifier {
  const BossPowerModifier({
    required this.id,
    required this.bossAttackBonus,
  });

  @override
  final String id;
  final int bossAttackBonus;

  @override
  int modifyAttackDamage(
    PlayerSide attackerSide,
    UnitInstance attacker,
    int baseDamage,
  ) {
    if (attackerSide == PlayerSide.enemy) {
      return baseDamage + bossAttackBonus;
    }
    return baseDamage;
  }
}

class TournamentEncounter {
  const TournamentEncounter({
    required this.round,
    required this.enemyName,
    required this.icon,
    required this.enemyLp,
    required this.difficulty,
    required this.enemyDeck,
    required this.goldReward,
    this.isMidBoss = false,
    this.isFinalBoss = false,
    this.specialRuleDesc,
    this.bossModifier,
  });

  final int round; // 1..8
  final String enemyName;
  final String icon;
  final int enemyLp;
  final AiDifficulty difficulty;
  final List<ElementType> enemyDeck;
  final int goldReward;
  final bool isMidBoss;
  final bool isFinalBoss;
  final String? specialRuleDesc;
  final RuleModifier? bossModifier;
}

class RelicsCatalog {
  RelicsCatalog._();

  static const List<RelicDef> all = [
    RelicDef(
      id: 'ember_core',
      name: 'Kor Kalbi',
      icon: '🔥',
      desc: 'Tüm saldırıların +1 ekstra hasar vurur.',
      allAttackBonus: 1,
    ),
    RelicDef(
      id: 'fusion_surge',
      name: 'Simya Taşkını',
      icon: '✨',
      desc: 'Füzyon canavarların +2 ekstra hasar vurur.',
      fusionAttackBonus: 2,
    ),
    RelicDef(
      id: 'haste_rune',
      name: 'Hız Rünü',
      icon: '⚡',
      desc: '2. turda sana +1 ekstra Hamle (3 AP) verir.',
      extraApOnTurn: 2,
    ),
    RelicDef(
      id: 'iron_vow',
      name: 'Demir Yemini',
      icon: '🛡️',
      desc: 'Turnuva maçlarına +4 ekstra maksimum LP ile başla.',
      playerBonusLp: 4,
    ),
    RelicDef(
      id: 'shadow_cloak',
      name: 'Gölge Pelerini',
      icon: '🌑',
      desc: '3. turda sana +1 ekstra Hamle (3 AP) verir.',
      extraApOnTurn: 3,
    ),
    RelicDef(
      id: 'blood_chalice',
      name: 'Kan Kadehi',
      icon: '🧪',
      desc: 'Her galibiyet sonrası +4 LP ekstra iyileşirsin.',
      postMatchHeal: 4,
    ),
  ];

  static RelicDef? byId(String id) {
    for (final r in all) {
      if (r.id == id) return r;
    }
    return null;
  }
}

/// 8-Match Roguelike Tournament ladder with Mid-Boss (Match 4 -> unlocks Poison)
/// and Final Boss (Match 8 -> unlocks Light).
class TournamentCatalog {
  TournamentCatalog._();

  static const List<TournamentEncounter> encounters = [
    TournamentEncounter(
      round: 1,
      enemyName: 'Kül Gözcüsü',
      icon: '🕯️',
      enemyLp: 14,
      difficulty: AiDifficulty.easy,
      goldReward: 20,
      enemyDeck: [
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.iron, ElementType.iron, ElementType.iron,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.lightning, ElementType.lightning, ElementType.lightning,
      ],
    ),
    TournamentEncounter(
      round: 2,
      enemyName: 'Demir Çekiççi',
      icon: '⚒️',
      enemyLp: 16,
      difficulty: AiDifficulty.easy,
      goldReward: 25,
      enemyDeck: [
        ElementType.iron, ElementType.iron, ElementType.iron, ElementType.iron,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.lightning, ElementType.lightning,
      ],
    ),
    TournamentEncounter(
      round: 3,
      enemyName: 'Şimşek Arayıcı',
      icon: '🌩️',
      enemyLp: 16,
      difficulty: AiDifficulty.normal,
      goldReward: 30,
      enemyDeck: [
        ElementType.lightning, ElementType.lightning, ElementType.lightning, ElementType.lightning,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.iron, ElementType.iron,
      ],
    ),
    TournamentEncounter(
      round: 4,
      enemyName: 'ARA BOSS: Veba Efendisi',
      icon: '☣️',
      enemyLp: 18,
      difficulty: AiDifficulty.normal,
      goldReward: 60,
      isMidBoss: true,
      specialRuleDesc: 'Ödül: 🧪 Zehir elementi (3 kart) & 16 kartlık deste açılır!',
      enemyDeck: [
        ElementType.poison, ElementType.poison, ElementType.poison, ElementType.poison,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.iron, ElementType.iron, ElementType.iron,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.lightning, ElementType.lightning, ElementType.lightning,
      ],
    ),
    TournamentEncounter(
      round: 5,
      enemyName: 'Gölge Suikastçısı',
      icon: '🥷',
      enemyLp: 18,
      difficulty: AiDifficulty.normal,
      goldReward: 35,
      enemyDeck: [
        ElementType.shadow, ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.poison, ElementType.poison, ElementType.poison,
        ElementType.lightning, ElementType.lightning, ElementType.lightning,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.iron, ElementType.iron, ElementType.iron,
      ],
    ),
    TournamentEncounter(
      round: 6,
      enemyName: 'Asit Muhafızı',
      icon: '🪲',
      enemyLp: 20,
      difficulty: AiDifficulty.normal,
      goldReward: 40,
      enemyDeck: [
        ElementType.iron, ElementType.iron, ElementType.iron, ElementType.iron,
        ElementType.poison, ElementType.poison, ElementType.poison, ElementType.poison,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.lightning, ElementType.lightning,
      ],
    ),
    TournamentEncounter(
      round: 7,
      enemyName: 'Kızıl Simyacı',
      icon: '🧙',
      enemyLp: 20,
      difficulty: AiDifficulty.hard,
      goldReward: 45,
      enemyDeck: [
        ElementType.fire, ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.lightning, ElementType.lightning, ElementType.lightning, ElementType.lightning,
        ElementType.poison, ElementType.poison, ElementType.poison,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.iron, ElementType.iron,
      ],
    ),
    TournamentEncounter(
      round: 8,
      enemyName: 'FİNAL BOSS: Işık Başmeleği',
      icon: '👼',
      enemyLp: 22,
      difficulty: AiDifficulty.hard,
      goldReward: 120,
      isFinalBoss: true,
      specialRuleDesc:
          'Boss Kuralı: Düşman birimleri +1 ATK vurur! Ödül: ✨ Işık (3 kart) & 20 kartlık deste!',
      bossModifier: BossPowerModifier(
        id: 'final_boss_aura',
        bossAttackBonus: 1,
      ),
      enemyDeck: [
        ElementType.light, ElementType.light, ElementType.light, ElementType.light,
        ElementType.iron, ElementType.iron, ElementType.iron,
        ElementType.fire, ElementType.fire, ElementType.fire,
        ElementType.shadow, ElementType.shadow, ElementType.shadow,
        ElementType.poison, ElementType.poison, ElementType.poison,
        ElementType.lightning, ElementType.lightning, ElementType.lightning, ElementType.lightning,
      ],
    ),
  ];
}
