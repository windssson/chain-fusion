import 'package:chain_fusion/app/config/game_settings.dart';
import 'package:chain_fusion/core/engine/models/match_models.dart';
import 'package:chain_fusion/core/engine/models/player_progress.dart';
import 'package:chain_fusion/core/engine/models/player_stats.dart';
import 'package:chain_fusion/features/codex/fusion_codex_screen.dart';
import 'package:chain_fusion/features/daily_puzzle/daily_puzzle_screen.dart';
import 'package:chain_fusion/features/deck_builder/deck_builder_screen.dart';
import 'package:chain_fusion/features/duel/duel_screen.dart';
import 'package:chain_fusion/features/duel/widgets/duel_card_widget.dart';
import 'package:chain_fusion/features/leaderboard/leaderboard_screen.dart';
import 'package:chain_fusion/features/profile/profile_screen.dart';
import 'package:chain_fusion/features/pvp/pvp_lobby_screen.dart';
import 'package:chain_fusion/features/quests/quests_rewards_screen.dart';
import 'package:chain_fusion/features/tournament/tournament_screen.dart';
import 'package:chain_fusion/main.dart';
import 'package:chain_fusion/services/progress_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapWithScreenUtil(Widget home) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (_, _) => MaterialApp(home: home),
  );
}

void main() {
  testWidgets(
    'GoRouter navigates cleanly across Lobby, Profile, Leaderboard, Quests, Codex, Deck, Tournament, Puzzle, and PvP',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final seeded = PlayerProgress.initial(guestId: 'guest_4242')
          .withRecordedMatch(
            const MatchRecord(
              id: 'm1',
              mode: MatchMode.freeDuel,
              opponentName: 'Simya Düellocusu',
              winner: MatchWinner.player,
              turnsPlayed: 5,
              remainingLp: 15,
              fusionsPerformed: 2,
              trapsActivated: 1,
              playedAtIso: '2026-12-26T22:00:00Z',
            ),
            fusionCounts: const {'fire+iron': 2},
          );
      final progressController = PlayerProgressController(seeded);

      await tester.pumpWidget(
        ChainFusionApp(progressController: progressController),
      );
      await tester.pump();

      expect(find.text('⚔️ CHAIN FUSION'), findsOneWidget);

      // 0. Profile & Match Stats
      await tester.tap(find.text('Profil →'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Google Hesabını Bağla'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -450));
      await tester.pump();
      expect(find.textContaining('Lav Golemi'), findsOneWidget);
      expect(find.text('ZAFER'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 1. Leaderboard & Leagues
      await tester.tap(find.text('🏅 Liderlik'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(find.textContaining('Bronz Simyacı'), findsWidgets);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 2. Daily Quests & 7-Day Check-In Claim
      await tester.tap(find.textContaining('🎁 Ödüller'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(QuestsRewardsScreen), findsOneWidget);
      await tester.tap(find.textContaining('Gün 1 Ödülünü Al'));
      await tester.pump();
      expect(find.text('Bugünkü Giriş Ödülü Alındı ✓'), findsOneWidget);
      expect(progressController.progress.gold, 20);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 3. Codex
      await tester.tap(find.textContaining('📖 Kodeks'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(FusionCodexScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 4. Deck Builder
      await tester.tap(find.textContaining('🃏 Deste'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DeckBuilderScreen), findsOneWidget);
      expect(find.textContaining('12 / 12 Kart'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 5. Tournament
      await tester.tap(find.text('🏆 Roguelike Turnuva (8 Maç)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(TournamentScreen), findsOneWidget);
      expect(find.textContaining('ARA BOSS: Veba Efendisi'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 6. Daily Puzzle
      await tester.tap(find.text('🧩 Bulmaca'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DailyPuzzleScreen), findsOneWidget);
      expect(find.textContaining('GÜNÜN ÖNE ÇIKAN BULMACASI'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 7. 1v1 PvP Lobby
      await tester.tap(find.text('🌐 1v1 PvP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PvpLobbyScreen), findsOneWidget);
      expect(find.text('Yakında Açılacak 🔒'), findsOneWidget);
    },
  );

  testWidgets('PvpLobbyScreen unlocks Ranked button when game_settings enables it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ChainFusionApp(
        settings: GameSettings(pvpRankedEnabled: true),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('🌐 1v1 PvP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(PvpLobbyScreen), findsOneWidget);
    expect(find.text('Dereceli Rakip Bul ⚔️'), findsOneWidget);
  });

  testWidgets('DuelScreen scales cleanly on compact 360x640 phone & supports summoning', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrapWithScreenUtil(
        const DuelScreen(
          initialStage: 1,
          aiStepDelay: Duration.zero,
          seed: 42,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Maç 1/3'), findsOneWidget);
    expect(find.text('Tur 1'), findsOneWidget);

    await tester.tap(find.byType(HandCardWidget).first);
    await tester.pump();
    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    expect(find.text('⚡ 1/2'), findsOneWidget);

    await tester.tap(find.text('Turu Bitir ⏭️'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tur 2'), findsOneWidget);
  });

  testWidgets('DuelScreen Stage 2 supports tap-to-fuse two core units', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrapWithScreenUtil(
        const DuelScreen(
          initialStage: 2,
          aiStepDelay: Duration.zero,
          seed: 7,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Maç 2/3'), findsOneWidget);

    await tester.tap(find.byType(HandCardWidget).at(0));
    await tester.pump();
    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    await tester.tap(find.byType(HandCardWidget).at(0));
    await tester.pump();
    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    await tester.tap(find.text('Turu Bitir ⏭️'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final playerUnits = find.byWidgetPredicate(
      (w) => w is BoardUnitCard && w.isPlayer,
    );
    expect(playerUnits, findsNWidgets(2));

    await tester.tap(playerUnits.at(0));
    await tester.pump();
    await tester.tap(playerUnits.at(1));
    await tester.pump();

    expect(find.text('Lav Golemi'), findsOneWidget);
  });
}
