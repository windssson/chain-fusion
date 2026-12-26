import '../models/match_models.dart';

/// All legal player/AI intents accepted by `MatchEngine.apply`.
sealed class MatchAction {
  const MatchAction(this.side);
  final PlayerSide side;
}

class SummonAction extends MatchAction {
  const SummonAction(
    super.side, {
    required this.handIndex,
    required this.lane,
  });

  final int handIndex;
  final int lane;
}

class SetTrapAction extends MatchAction {
  const SetTrapAction(
    super.side, {
    required this.handIndex,
    required this.trapSlot,
  });

  final int handIndex;
  final int trapSlot;
}

class FuseAction extends MatchAction {
  const FuseAction(
    super.side, {
    required this.sourceLane,
    required this.targetLane,
  });

  final int sourceLane;
  final int targetLane;
}

class AttackAction extends MatchAction {
  const AttackAction(super.side, {required this.lane});

  final int lane;
}

class ChainActivateTrapAction extends MatchAction {
  const ChainActivateTrapAction(super.side, {required this.trapSlot});

  final int trapSlot;
}

class ChainPassAction extends MatchAction {
  const ChainPassAction(super.side);
}

class EndTurnAction extends MatchAction {
  const EndTurnAction(super.side);
}
