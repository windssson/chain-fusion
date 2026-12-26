import '../engine/models/element_type.dart';
import '../engine/models/match_models.dart';
import 'elements_catalog.dart';

/// A curated 1-Turn Lethal Puzzle ("Win on this exact turn!").
class DailyPuzzleDef {
  const DailyPuzzleDef({
    required this.id,
    required this.title,
    required this.hint,
    required this.parMoves,
    required this.goldReward,
    required this.buildState,
  });

  final String id;
  final String title;
  final String hint;
  final int parMoves;
  final int goldReward;
  final MatchState Function() buildState;
}

UnitInstance _unit(int uid, ElementType el) {
  final def = ElementsCatalog.of(el);
  return UnitInstance(
    uid: uid,
    name: def.name,
    icon: def.icon,
    atk: def.atk,
    hp: def.hp,
    maxHp: def.hp,
    isFusion: false,
    coreElement: el,
  );
}

/// 5 mathematically verified 1-Turn Lethal Puzzles rotating daily.
class DailyPuzzlesCatalog {
  DailyPuzzlesCatalog._();

  static final List<DailyPuzzleDef> all = [
    DailyPuzzleDef(
      id: 'puzzle_plasma_burst',
      title: '1. Plazma Darbesi',
      hint: '🔥 + ⚡ birleştirip Plazma Ejderi’nin iniş şokunu kullan!',
      parMoves: 2,
      goldReward: 30,
      buildState: () => MatchState(
        config: const MatchConfig(
          playerStartingLp: 10,
          enemyStartingLp: 10,
          allowFusion: true,
          allowTraps: true,
        ),
        turn: 2,
        activeSide: PlayerSide.player,
        apRemaining: 2,
        nextUid: 10,
        player: PlayerState(
          lp: 10,
          maxLp: 10,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(1, ElementType.fire),
            _unit(2, ElementType.lightning),
            null,
          ],
          traps: [null, null],
        ),
        enemy: PlayerState(
          lp: 10,
          maxLp: 10,
          deck: const [ElementType.iron],
          hand: const [],
          units: [null, _unit(3, ElementType.iron), null],
          traps: [null, null],
        ),
      ),
    ),
    DailyPuzzleDef(
      id: 'puzzle_shadow_counter',
      title: '2. Gölge Ters Köşesi',
      hint: 'Rakibin kapalı ✨ Aynası var! Önce 🌑 Gölge tuzağı kur, sonra saldır.',
      parMoves: 2,
      goldReward: 35,
      buildState: () => MatchState(
        config: const MatchConfig(
          playerStartingLp: 8,
          enemyStartingLp: 4,
          allowFusion: true,
          allowTraps: true,
        ),
        turn: 2,
        activeSide: PlayerSide.player,
        apRemaining: 2,
        nextUid: 20,
        player: PlayerState(
          lp: 8,
          maxLp: 8,
          deck: const [ElementType.iron],
          hand: const [ElementType.shadow],
          units: [_unit(11, ElementType.fire), null, null],
          traps: [null, null],
        ),
        enemy: PlayerState(
          lp: 4,
          maxLp: 4,
          deck: const [ElementType.iron],
          hand: const [],
          units: [null, null, null],
          traps: const [
            TrapInstance(uid: 12, element: ElementType.light),
            null,
          ],
        ),
      ),
    ),
    DailyPuzzleDef(
      id: 'puzzle_ash_pierce',
      title: '3. Kül Delicisi',
      hint: 'Demir duvarı aşmak için 🔥 + 🌑 birleştir → Delici hasar!',
      parMoves: 2,
      goldReward: 35,
      buildState: () => MatchState(
        config: const MatchConfig(
          playerStartingLp: 10,
          enemyStartingLp: 2,
          allowFusion: true,
          allowTraps: true,
        ),
        turn: 2,
        activeSide: PlayerSide.player,
        apRemaining: 2,
        nextUid: 30,
        player: PlayerState(
          lp: 10,
          maxLp: 10,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(21, ElementType.fire),
            _unit(22, ElementType.shadow),
            null,
          ],
          traps: [null, null],
        ),
        enemy: PlayerState(
          lp: 2,
          maxLp: 2,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(23, ElementType.iron),
            _unit(24, ElementType.iron),
            _unit(25, ElementType.iron),
          ],
          traps: [null, null],
        ),
      ),
    ),
    DailyPuzzleDef(
      id: 'puzzle_direct_assassin',
      title: '4. Duvarı Aşan Şimşek',
      hint: '3 şerit de dolu! ⚡ + 🌑 birleştir → Fırtına Suikastçısı direkt LP vurur!',
      parMoves: 2,
      goldReward: 40,
      buildState: () => MatchState(
        config: const MatchConfig(
          playerStartingLp: 10,
          enemyStartingLp: 6,
          allowFusion: true,
          allowTraps: true,
        ),
        turn: 2,
        activeSide: PlayerSide.player,
        apRemaining: 2,
        nextUid: 40,
        player: PlayerState(
          lp: 10,
          maxLp: 10,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(31, ElementType.lightning),
            _unit(32, ElementType.shadow),
            null,
          ],
          traps: [null, null],
        ),
        enemy: PlayerState(
          lp: 6,
          maxLp: 6,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(33, ElementType.iron),
            _unit(34, ElementType.iron),
            _unit(35, ElementType.iron),
          ],
          traps: [null, null],
        ),
      ),
    ),
    DailyPuzzleDef(
      id: 'puzzle_mega_thunder',
      title: '5. Gök Gürültüsü',
      hint: 'Aynı iki elementi (⚡ + ⚡) birleştirip Mega Yıldırım’ı indir!',
      parMoves: 2,
      goldReward: 45,
      buildState: () => MatchState(
        config: const MatchConfig(
          playerStartingLp: 10,
          enemyStartingLp: 11,
          allowFusion: true,
          allowTraps: true,
        ),
        turn: 2,
        activeSide: PlayerSide.player,
        apRemaining: 2,
        nextUid: 50,
        player: PlayerState(
          lp: 10,
          maxLp: 10,
          deck: const [ElementType.iron],
          hand: const [],
          units: [
            _unit(41, ElementType.lightning),
            _unit(42, ElementType.lightning),
            null,
          ],
          traps: [null, null],
        ),
        enemy: PlayerState(
          lp: 11,
          maxLp: 11,
          deck: const [ElementType.iron],
          hand: const [],
          units: [null, _unit(43, ElementType.iron), null],
          traps: [null, null],
        ),
      ),
    ),
  ];

  /// Picks today's featured puzzle deterministically from the calendar date.
  static DailyPuzzleDef forDate(DateTime date) {
    final dayNumber = DateTime.utc(date.year, date.month, date.day)
        .difference(DateTime.utc(2026, 1, 1))
        .inDays;
    final idx = ((dayNumber % all.length) + all.length) % all.length;
    return all[idx];
  }
}
