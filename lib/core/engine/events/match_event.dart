import '../models/element_type.dart';
import '../models/match_models.dart';

/// Ordered visual/audio/VFX events emitted by `MatchEngine.apply`.
/// Flutter UI and Flame `ArenaVfxGame` consume these without running game rules.
sealed class MatchEvent {
  const MatchEvent();
}

class CardDrawnEvent extends MatchEvent {
  const CardDrawnEvent({required this.side, required this.element});
  final PlayerSide side;
  final ElementType element;
}

class UnitSummonedEvent extends MatchEvent {
  const UnitSummonedEvent({
    required this.side,
    required this.lane,
    required this.unit,
  });
  final PlayerSide side;
  final int lane;
  final UnitInstance unit;
}

class TrapSetEvent extends MatchEvent {
  const TrapSetEvent({required this.side, required this.trapSlot});
  final PlayerSide side;
  final int trapSlot;
}

class TrapBrokenEvent extends MatchEvent {
  const TrapBrokenEvent({
    required this.side,
    required this.trapSlot,
    required this.element,
  });
  final PlayerSide side;
  final int trapSlot;
  final ElementType element;
}

class FusionCompletedEvent extends MatchEvent {
  const FusionCompletedEvent({
    required this.side,
    required this.sourceLane,
    required this.targetLane,
    required this.fusion,
  });
  final PlayerSide side;
  final int sourceLane;
  final int targetLane;
  final UnitInstance fusion;
}

class AttackDeclaredEvent extends MatchEvent {
  const AttackDeclaredEvent({
    required this.attackerSide,
    required this.lane,
    required this.directLpAttack,
  });
  final PlayerSide attackerSide;
  final int lane;
  final bool directLpAttack;
}

class TrapRevealedEvent extends MatchEvent {
  const TrapRevealedEvent({
    required this.owner,
    required this.trapSlot,
    required this.element,
    required this.linkIndex,
  });
  final PlayerSide owner;
  final int trapSlot;
  final ElementType element;
  final int linkIndex;
}

class ChainLinkNegatedEvent extends MatchEvent {
  const ChainLinkNegatedEvent({
    required this.negatedLinkIndex,
    required this.byLinkIndex,
  });
  final int negatedLinkIndex;
  final int byLinkIndex;
}

class TrapResolvedEvent extends MatchEvent {
  const TrapResolvedEvent({
    required this.owner,
    required this.element,
    required this.linkIndex,
    required this.summary,
  });
  final PlayerSide owner;
  final ElementType element;
  final int linkIndex;
  final String summary;
}

class UnitDamagedEvent extends MatchEvent {
  const UnitDamagedEvent({
    required this.side,
    required this.lane,
    required this.damage,
  });
  final PlayerSide side;
  final int lane;
  final int damage;
}

class UnitDestroyedEvent extends MatchEvent {
  const UnitDestroyedEvent({
    required this.side,
    required this.lane,
    required this.unitName,
  });
  final PlayerSide side;
  final int lane;
  final String unitName;
}

class UnitRebornEvent extends MatchEvent {
  const UnitRebornEvent({
    required this.side,
    required this.lane,
    required this.unitName,
  });
  final PlayerSide side;
  final int lane;
  final String unitName;
}

class LpChangedEvent extends MatchEvent {
  const LpChangedEvent({
    required this.side,
    required this.delta,
    required this.newLp,
  });
  final PlayerSide side;
  final int delta;
  final int newLp;
}

class TurnChangedEvent extends MatchEvent {
  const TurnChangedEvent({required this.turn, required this.activeSide});
  final int turn;
  final PlayerSide activeSide;
}

class MatchEndedEvent extends MatchEvent {
  const MatchEndedEvent({required this.winner});
  final MatchWinner winner;
}
