import 'package:go_router/go_router.dart';

import '../../core/engine/models/element_type.dart';
import '../../core/engine/models/match_models.dart';
import '../../core/engine/models/player_stats.dart';
import '../../core/engine/modifiers/rule_modifier.dart';
import '../../features/codex/fusion_codex_screen.dart';
import '../../features/daily_puzzle/daily_puzzle_screen.dart';
import '../../features/deck_builder/deck_builder_screen.dart';
import '../../features/duel/duel_screen.dart';
import '../../features/leaderboard/leaderboard_screen.dart';
import '../../features/lobby/home_lobby_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/pvp/pvp_lobby_screen.dart';
import '../../features/quests/quests_rewards_screen.dart';
import '../../features/tournament/tournament_screen.dart';
import '../../services/progress_service.dart';
import '../config/game_settings.dart';

/// Named route paths for GoRouter navigation across Chain Fusion.
class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String duel = '/duel';
  static const String tournament = '/tournament';
  static const String deck = '/deck';
  static const String codex = '/codex';
  static const String puzzle = '/puzzle';
  static const String pvp = '/pvp';
  static const String profile = '/profile';
  static const String leaderboard = '/leaderboard';
  static const String quests = '/quests';
}

/// Typed navigation payload passed to `/duel` via `context.push(AppRoutes.duel, extra: ...)`.
class DuelRouteArgs {
  const DuelRouteArgs({
    this.initialStage = 1,
    this.initialDifficulty = AiDifficulty.easy,
    this.customPlayerDeck,
    this.customEnemyDeck,
    this.customConfig,
    this.customInitialState,
    this.customBadge,
    this.customEnemyName,
    this.customRuleBanner,
    this.modifiers = const [],
    this.matchMode,
    this.returnResultOnFinish = false,
    this.aiStepDelay = const Duration(milliseconds: 420),
    this.seed,
  });

  final int initialStage;
  final AiDifficulty initialDifficulty;
  final List<ElementType>? customPlayerDeck;
  final List<ElementType>? customEnemyDeck;
  final MatchConfig? customConfig;
  final MatchState? customInitialState;
  final String? customBadge;
  final String? customEnemyName;
  final String? customRuleBanner;
  final List<RuleModifier> modifiers;
  final MatchMode? matchMode;
  final bool returnResultOnFinish;
  final Duration aiStepDelay;
  final int? seed;
}

/// Centralized declarative GoRouter factory for Chain Fusion.
GoRouter createAppRouter({
  required GameSettings settings,
  required PlayerProgressController progressController,
}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => HomeLobbyScreen(
          settings: settings,
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.duel,
        builder: (context, state) {
          final args = state.extra is DuelRouteArgs
              ? state.extra! as DuelRouteArgs
              : const DuelRouteArgs();
          return DuelScreen(
            initialStage: args.initialStage,
            initialDifficulty: args.initialDifficulty,
            sharedDiscoveredFusions: Set<String>.from(
              progressController.progress.discoveredFusions,
            ),
            customPlayerDeck: args.customPlayerDeck,
            customEnemyDeck: args.customEnemyDeck,
            customConfig: args.customConfig,
            customInitialState: args.customInitialState,
            customBadge: args.customBadge,
            customEnemyName: args.customEnemyName,
            customRuleBanner: args.customRuleBanner,
            modifiers: args.modifiers,
            matchMode: args.matchMode,
            returnResultOnFinish: args.returnResultOnFinish,
            aiStepDelay: args.aiStepDelay,
            seed: args.seed,
            onFusionsDiscovered: progressController.addDiscoveredFusions,
            onMatchRecorded: progressController.recordMatchResult,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.tournament,
        builder: (context, state) => TournamentScreen(
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.deck,
        builder: (context, state) => DeckBuilderScreen(
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.codex,
        builder: (context, state) {
          final overrideSet = state.extra is Set<String>
              ? state.extra! as Set<String>
              : progressController.progress.discoveredFusions;
          return FusionCodexScreen(discoveredFusions: overrideSet);
        },
      ),
      GoRoute(
        path: AppRoutes.puzzle,
        builder: (context, state) => DailyPuzzleScreen(
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.pvp,
        builder: (context, state) => PvpLobbyScreen(
          settings: settings,
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => ProfileScreen(
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        builder: (context, state) => LeaderboardScreen(
          progressController: progressController,
        ),
      ),
      GoRoute(
        path: AppRoutes.quests,
        builder: (context, state) => QuestsRewardsScreen(
          progressController: progressController,
        ),
      ),
    ],
  );
}
