import '../models/match_models.dart';

/// Extensible rule-modifier hook for Roguelike Relics and Tournament Boss rules.
/// Keeps special rules decoupled from core engine branches.
abstract class RuleModifier {
  const RuleModifier();

  String get id;

  /// Adjust starting AP for a given side on turn start.
  int modifyTurnAp(PlayerSide side, int turn, int baseAp) => baseAp;

  /// Adjust attack damage before applying to target/LP.
  int modifyAttackDamage(
    PlayerSide attackerSide,
    UnitInstance attacker,
    int baseDamage,
  ) => baseDamage;
}
