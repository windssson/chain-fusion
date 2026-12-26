import 'package:chain_fusion/features/codex/fusion_codex_screen.dart';
import 'package:chain_fusion/features/duel/duel_screen.dart';
import 'package:chain_fusion/features/duel/widgets/duel_card_widget.dart';
import 'package:chain_fusion/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('ChainFusionApp lobby renders and opens Fusion Codex', (
    tester,
  ) async {
    await tester.pumpWidget(const ChainFusionApp());
    await tester.pump();

    expect(find.text('⚔️ CHAIN FUSION'), findsOneWidget);
    expect(find.textContaining('21 Kombinasyon'), findsOneWidget);

    await tester.tap(find.text('📖 Füzyon Kodeksi (21 Tarif)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(FusionCodexScreen), findsOneWidget);
    expect(find.textContaining('Lav Golemi'), findsOneWidget);
  });

  testWidgets('DuelScreen allows summoning a card and ending turn cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: DuelScreen(
          initialStage: 1,
          aiStepDelay: Duration.zero,
          seed: 42,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Maç 1/3'), findsOneWidget);
    expect(find.text('Tur 1'), findsOneWidget);

    // Select first card in hand (Ateş) and summon to player lane 1
    await tester.tap(find.byType(HandCardWidget).first);
    await tester.pump();

    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    expect(find.text('⚡ 1/2'), findsOneWidget);

    // End turn -> AI plays Turn 1 -> returns to Player Turn 2
    await tester.tap(find.text('Turu Bitir ⏭️'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tur 2'), findsOneWidget);
  });

  testWidgets('DuelScreen Stage 2 supports tap-to-fuse two core units', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: DuelScreen(
          initialStage: 2,
          aiStepDelay: Duration.zero,
          seed: 7,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Maç 2/3'), findsOneWidget);

    // Summon Fire (hand[0]) to Lane 1
    await tester.tap(find.byType(HandCardWidget).at(0));
    await tester.pump();
    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    // Summon Iron (now hand[0]) to Lane 2
    await tester.tap(find.byType(HandCardWidget).at(0));
    await tester.pump();
    await tester.tap(find.text('+ İndir').first);
    await tester.pump();

    // End Turn 1 to refresh AP for Turn 2
    await tester.tap(find.text('Turu Bitir ⏭️'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tur 2'), findsOneWidget);

    // Tap Player's two BoardUnitCards -> Live Fusion into Lav Golemi!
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
