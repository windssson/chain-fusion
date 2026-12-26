import 'package:chain_fusion/features/codex/fusion_codex_screen.dart';
import 'package:chain_fusion/features/deck_builder/deck_builder_screen.dart';
import 'package:chain_fusion/features/duel/duel_screen.dart';
import 'package:chain_fusion/features/duel/widgets/duel_card_widget.dart';
import 'package:chain_fusion/features/tournament/tournament_screen.dart';
import 'package:chain_fusion/main.dart';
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
  testWidgets('ChainFusionApp lobby renders and opens Codex, Deck Builder, and Tournament', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChainFusionApp());
    await tester.pump();

    expect(find.text('⚔️ CHAIN FUSION'), findsOneWidget);
    expect(find.text('🏆 Roguelike Turnuva (8 Maç)'), findsOneWidget);

    // Open Fusion Codex
    await tester.tap(find.textContaining('📖 Kodeks'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FusionCodexScreen), findsOneWidget);
    expect(find.textContaining('Lav Golemi'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Open Deck Builder (12/12 starter deck)
    await tester.tap(find.textContaining('🃏 Deste'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(DeckBuilderScreen), findsOneWidget);
    expect(find.textContaining('12 / 12 Kart'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Open 8-Match Roguelike Tournament
    await tester.tap(find.text('🏆 Roguelike Turnuva (8 Maç)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TournamentScreen), findsOneWidget);
    expect(find.textContaining('ARA BOSS: Veba Efendisi'), findsOneWidget);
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
