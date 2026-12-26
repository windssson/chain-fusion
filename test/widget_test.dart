import 'package:chain_fusion/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ChainFusionApp renders lobby shell cleanly', (tester) async {
    await tester.pumpWidget(const ChainFusionApp());
    await tester.pump();

    expect(find.text('⚔️ CHAIN FUSION'), findsOneWidget);
    expect(find.textContaining('21 Kombinasyon'), findsOneWidget);
  });
}
