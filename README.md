# ⚔️ CHAIN FUSION

**3-Lane Dark Fantasy / Alchemy Strategy Card Duel** built with **Flutter + Flame + Supabase**.

## Core Mechanics (3 Pure Rules)
1. **3-Lane Opposing Combat:** 3 front combat lanes + 2 face-down trap slots. Units attack strictly opposite their lane (empty lane → direct LP damage, 20 LP, 2 AP/turn, no Turn 1 attacks).
2. **Live On-Board Fusion:** Combine any 2 basic units on the board (`1 AP`) into 1 of **21 hybrid / Mega Fusion monsters** in the target lane, vacating the source lane.
3. **Single-Effect Face-Down Traps & Reverse Chain:** Every card has one printed trap effect. Defenders can flip traps when attacked; attackers can counter enemy traps with `🌑 Shadow (Cancel)`. Chains resolve in reverse order (LIFO).

## Architecture
- `lib/core/` — **100% Pure Dart `MatchEngine` & `DuelAi`** (zero Flutter dependency; deterministic `MatchAction -> (MatchState, List<MatchEvent>)`).
- `lib/vfx/` — Transparent **Flame** `ArenaVfxGame` overlay for ambient alchemy embers and combat/fusion bursts.
- `lib/app/` & `lib/services/` — Dark Fantasy Alchemy theme + `SupabaseService` (`game_settings` remote feature flags for toggling 1v1 Ranked PvP without app updates).
- `supabase/migrations/` — Initial Postgres schema with strict RLS on `match_secrets` to prevent hidden-trap peeking.

## Getting Started

```bash
# Run unit & widget tests
flutter test

# Run locally (offline mode by default)
flutter run

# Run connected to Supabase
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

## Roadmap
- [x] **Week 1:** Pure Dart `MatchEngine`, 6 elements (12-card starter pool), 21 fusions, Reverse LIFO Chain, `DuelAi` (Easy/Normal/Hard), Supabase SQL schema & RLS, unit tests
- [x] **Week 2:** Vertical Dark Fantasy Duel UI, drag-and-drop & tap controls, Visual VS Chain panel, 3-Mini-Match onboarding, Fusion Codex, Flame VFX bridge
- [x] **Week 3:** `flutter_screenutil` responsive scaling (`390×844`), 12→16→20 card unlock progression, Deck Builder, 8-match Roguelike Tournament (6 Relics + 2 Bosses), local `SharedPreferences` save
- [x] **Week 4:** `go_router` declarative navigation (`AppRouter`), 5 Daily 1-Turn Lethal Puzzles, `game_settings`-gated 1v1 PvP Lobby + 15s Bot Fallback, Supabase Edge Functions (`match-create`, `match-join`, `match-action`)
- [x] **Milestone 5:** Guest-first auth (`signInAnonymously`), lossless Google account linking (`linkIdentity`), Dark Fantasy Profile & Match Statistics (`/profile`), automatic telemetry, and `match_history` SQL migration
- [x] **Milestone 6:** 7-Tier Alchemy League & ELO system, Global/League Leaderboard (`/leaderboard` + `leaderboard_view`), 3 Daily Quests + Bonus Chest, 7-Day Login Streak, and League/Codex Milestone Rewards (`/quests`)
