import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/ui/molecules/sale_row.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';
import 'package:quoin/src/ui/organisms/quoin_line_chart.dart';

import '../../amount_leaks.dart';
import '../../helpers.dart';

void main() {
  Future<void> open(WidgetTester tester, String location) async {
    ProviderScope.containerOf(tester.element(find.byType(QuoinApp)))
        .read(routerProvider)
        .push<void>(location)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    ProviderScope.containerOf(tester.element(find.byType(QuoinApp)))
        .read(routerProvider)
        .pop();
    await tester.pumpAndSettle();
  }

  testWidgets('shown, the known amounts are on Home: the check can fail', (
    tester,
  ) async {
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    final amounts = await knownAmounts(tester);
    final shown = screenTexts(tester).shown.join('\n');
    expect(amounts.where(shown.contains), isNotEmpty);
  });

  testWidgets('hidden, no screen shows or reads out an amount', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(
      tester,
      prefs: {'locale': 'es', 'amountsHidden': true},
      sample: true,
    );
    final amounts = await knownAmounts(tester);
    expect(amounts.length, greaterThan(20));
    expect(find.textContaining(QuoinFormat.hiddenMark), findsWidgets);

    await expectAmountsHidden(tester, amounts, screen: 'Inicio');

    await tester.tap(
      find.descendant(
        of: find.byType(QuoinBottomBar),
        matching: find.text('Cartera'),
      ),
    );
    await tester.pumpAndSettle();
    await expectAmountsHidden(tester, amounts, screen: 'Cartera');

    for (final id in ['IE00QSAMPLE1', 'IE00QSAMPLE7']) {
      await open(tester, Routes.instrument(id));
      for (final chart in tester.widgetList<QuoinLineChart>(
        find.byType(QuoinLineChart),
      )) {
        expect(chart.marks, isEmpty, reason: 'the trades are the user\'s');
        expect(chart.reference, isNull, reason: 'so is the average price');
      }
      await expectAmountsHidden(tester, amounts, screen: 'ficha $id');
      await back(tester);
    }

    await open(tester, Routes.movements);
    await expectAmountsHidden(tester, amounts, screen: 'Movimientos');
    await back(tester);

    await open(tester, Routes.realized);
    await expectAmountsHidden(tester, amounts, screen: 'Realizado');
    await tester.tap(find.byType(SaleRow).first);
    await tester.pumpAndSettle();
    await expectAmountsHidden(tester, amounts, screen: 'hoja de venta');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await back(tester);

    await open(tester, Routes.realizedTax);
    await expectAmountsHidden(tester, amounts, screen: 'Fiscal');
    await tester.ensureVisible(find.byType(SaleRow).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SaleRow).first);
    await tester.pumpAndSettle();
    await expectAmountsHidden(tester, amounts, screen: 'hoja fiscal');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await back(tester);

    await open(tester, Routes.importSample);
    await tester.ensureVisible(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    await expectAmountsHidden(tester, amounts, screen: 'importación');
    final detail = screenTexts(tester).shown.join('\n');
    expect(detail, contains(QuoinFormat.hiddenMark));
    await back(tester);

    await open(tester, Routes.sync);
    await expectAmountsHidden(tester, amounts, screen: 'sincronización');

    semantics.dispose();
  });
}
