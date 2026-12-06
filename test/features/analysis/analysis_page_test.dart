import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/features/tax/presentation/pages/realized_page.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';

import '../../helpers.dart';

void main() {
  testWidgets('the year sums up the tax, and the tools are still to come', (
    tester,
  ) async {
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await tester.tap(
      find.descendant(
        of: find.byType(QuoinBottomBar),
        matching: find.text('Análisis'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Realizado y fiscal'), findsOneWidget);
    expect(find.text('Ganancias y pérdidas'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Proyección'),
      200,
      scrollable: verticalLists.first,
    );
    expect(find.text('Próximamente'), findsNWidgets(4));

    await tester.tap(find.text('Ventas'));
    await tester.pumpAndSettle();
    expect(find.byType(RealizedPage), findsOneWidget);
  });
}
