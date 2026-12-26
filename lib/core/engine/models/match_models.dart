import '../../data/fusions_catalog.dart';
import 'element_type.dart';

enum PlayerSide {
  player,
  enemy;

  PlayerSide get opponent =>
      this == PlayerSide.player ? PlayerSide.enemy : PlayerSide.player;
}

enum AiDifficulty { easy, normal, hard }

enum MatchWinner { player, enemy, draw }

class UnitInstance {
  const UnitInstance({
    required this.uid,
    required this.name,
    required this.icon,
    required this.atk,
    required this.hp,
    required this.maxHp,
    required this.isFusion,
    this.coreElement,
    this.fusionKey,
    this.ability,
    this.hasAttacked = false,
    this.rebirthUsed = false,
  });

  final int uid;
  final String name;
  final String icon;
  final int atk;
  final int hp;
  final int maxHp;
  final bool isFusion;
  final ElementType? coreElement;
  final String? fusionKey;
  final FusionAbility? ability;
  final bool hasAttacked;
  final bool rebirthUsed;

  UnitInstance copyWith({
    int? atk,
    int? hp,
    int? maxHp,
    bool? hasAttacked,
    bool? rebirthUsed,
  }) {
    return UnitInstance(
      uid: uid,
      name: name,
      icon: icon,
      atk: atk ?? this.atk,
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      isFusion: isFusion,
      coreElement: coreElement,
      fusionKey: fusionKey,
      ability: ability,
      hasAttacked: hasAttacked ?? this.hasAttacked,
      rebirthUsed: rebirthUsed ?? this.rebirthUsed,
    );
  }
}

class TrapInstance {
  const TrapInstance({
    required this.uid,
    required this.element,
  });

  final int uid;
  final ElementType element;
}

class PlayerState {
  const PlayerState({
    required this.lp,
    required this.maxLp,
    required this.deck,
    required this.hand,
    required this.units,
    required this.traps,
  });

  final int lp;
  final int maxLp;
  final List<ElementType> deck;
  final List<ElementType> hand;

  /// Always length 3 (Şerit 0, 1, 2).
  final List<UnitInstance?> units;

  /// Always length 2 (Tuzak slotu 0, 1).
  final List<TrapInstance?> traps;

  int get trapCount => traps.where((t) => t != null).length;
  int get unitCount => units.where((u) => u != null).length;

  PlayerState copyWith({
    int? lp,
    int? maxLp,
    List<ElementType>? deck,
    List<ElementType>? hand,
    List<UnitInstance?>? units,
    List<TrapInstance?>? traps,
  }) {
    return PlayerState(
      lp: lp ?? this.lp,
      maxLp: maxLp ?? this.maxLp,
      deck: deck ?? List<ElementType>.from(this.deck),
      hand: hand ?? List<ElementType>.from(this.hand),
      units: units ?? List<UnitInstance?>.from(this.units),
      traps: traps ?? List<TrapInstance?>.from(this.traps),
    );
  }
}

enum ChainLinkType { attack, trap }

class ChainLink {
  const ChainLink({
    required this.type,
    required this.owner,
    this.element,
    this.negated = false,
    this.resolved = false,
  });

  final ChainLinkType type;
  final PlayerSide owner;
  final ElementType? element;
  final bool negated;
  final bool resolved;

  ChainLink copyWith({bool? negated, bool? resolved}) {
    return ChainLink(
      type: type,
      owner: owner,
      element: element,
      negated: negated ?? this.negated,
      resolved: resolved ?? this.resolved,
    );
  }
}

class ChainState {
  const ChainState({
    required this.attackerSide,
    required this.lane,
    required this.directLpAttack,
    required this.waitingFor,
    required this.consecutivePasses,
    required this.links,
  });

  final PlayerSide attackerSide;
  final int lane;
  final bool directLpAttack;
  final PlayerSide waitingFor;
  final int consecutivePasses;
  final List<ChainLink> links;

  PlayerSide get defenderSide => attackerSide.opponent;

  ChainState copyWith({
    PlayerSide? waitingFor,
    int? consecutivePasses,
    List<ChainLink>? links,
  }) {
    return ChainState(
      attackerSide: attackerSide,
      lane: lane,
      directLpAttack: directLpAttack,
      waitingFor: waitingFor ?? this.waitingFor,
      consecutivePasses: consecutivePasses ?? this.consecutivePasses,
      links: links ?? List<ChainLink>.from(this.links),
    );
  }
}

class MatchConfig {
  const MatchConfig({
    this.playerStartingLp = 20,
    this.enemyStartingLp = 20,
    this.maxLpCap = 30,
    this.maxHandSize = 5,
    this.apPerTurn = 2,
    this.allowFusion = true,
    this.allowTraps = true,
  });

  final int playerStartingLp;
  final int enemyStartingLp;
  final int maxLpCap;
  final int maxHandSize;
  final int apPerTurn;
  final bool allowFusion;
  final bool allowTraps;

  /// 3-Mini-Match progressive onboarding configs.
  static const MatchConfig onboarding1 = MatchConfig(
    playerStartingLp: 12,
    enemyStartingLp: 8,
    allowFusion: false,
    allowTraps: false,
  );

  static const MatchConfig onboarding2 = MatchConfig(
    playerStartingLp: 16,
    enemyStartingLp: 12,
    allowFusion: true,
    allowTraps: false,
  );

  static const MatchConfig onboarding3 = MatchConfig(
    playerStartingLp: 18,
    enemyStartingLp: 14,
    allowFusion: true,
    allowTraps: true,
  );
}

class MatchState {
  const MatchState({
    required this.config,
    required this.turn,
    required this.activeSide,
    required this.apRemaining,
    required this.nextUid,
    required this.player,
    required this.enemy,
    this.chain,
    this.winner,
  });

  final MatchConfig config;
  final int turn;
  final PlayerSide activeSide;
  final int apRemaining;
  final int nextUid;
  final PlayerState player;
  final PlayerState enemy;
  final ChainState? chain;
  final MatchWinner? winner;

  bool get isGameOver => winner != null;

  PlayerState sideOf(PlayerSide side) =>
      side == PlayerSide.player ? player : enemy;

  MatchState withSide(PlayerSide side, PlayerState next) {
    return side == PlayerSide.player
        ? copyWith(player: next)
        : copyWith(enemy: next);
  }

  MatchState copyWith({
    int? turn,
    PlayerSide? activeSide,
    int? apRemaining,
    int? nextUid,
    PlayerState? player,
    PlayerState? enemy,
    ChainState? chain,
    bool clearChain = false,
    MatchWinner? winner,
  }) {
    return MatchState(
      config: config,
      turn: turn ?? this.turn,
      activeSide: activeSide ?? this.activeSide,
      apRemaining: apRemaining ?? this.apRemaining,
      nextUid: nextUid ?? this.nextUid,
      player: player ?? this.player,
      enemy: enemy ?? this.enemy,
      chain: clearChain ? null : (chain ?? this.chain),
      winner: winner ?? this.winner,
    );
  }
}
