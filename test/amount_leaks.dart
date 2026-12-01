import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/tax/domain/entities/realized_report.dart';
import 'package:quoin/src/features/tax/presentation/providers/tax_providers.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';
import 'package:quoin_core/quoin_core.dart';

import 'helpers.dart';

Future<Set<String>> knownAmounts(WidgetTester tester) async {
  final scope = ProviderScope.containerOf(
    tester.element(find.byType(QuoinApp)),
  );
  const format = QuoinFormat('es');
  String money(Money? m) => m == null
      ? ''
      : format
            .money(m.isNegative ? m.negate() : m)
            .replaceAll(' €', '');
  String quantity(Dec q) => format.quantity(q.abs());

  final overview = switch (await scope.read(portfolioOverviewProvider.future)) {
    Ok(:final value) => value,
    Err() => throw StateError('no portfolio'),
  };
  final movements = switch (await scope.read(movementsProvider.future)) {
    Ok(:final value) => value.rows,
    Err() => throw StateError('no movements'),
  };
  final report = switch (await scope.read(realizedReportProvider.future)) {
    Ok(:final value) => value,
    Err() => throw StateError('no report'),
  };
  final summary = overview.summary;
  final year = report.defaultYear;
  final view = year == null ? null : report.taxYear(year);
  return {
    money(summary.totalValue),
    money(summary.totalInvested),
    money(summary.unrealizedPnL),
    for (final h in overview.holdings) ...[
      money(h.value.marketValue),
      money(h.value.unrealizedPnL),
      money(h.position.costBasis),
      money(h.position.averageCost),
      quantity(h.position.quantity),
    ],
    for (final m in movements) money(m.amount),
    for (final line in report.sales) ...[
      money(line.sale.realizedPnL),
      money(line.sale.costBasis),
      money(line.sale.grossAmount),
      quantity(line.sale.quantity),
    ],
    if (year != null) ...[
      money(
        SalesTotals([
          for (final s in report.sales)
            if (s.year == year) s,
        ]).realized,
      ),
      money(view!.quota),
      money(Money.of(view.savingsBase)),
    ],
  }..removeWhere((text) => text.length < 5);
}

/// What the screen says now, on it and to the screen reader.
({List<String> shown, List<String> spoken}) screenTexts(WidgetTester tester) {
  final spoken = <String>[];
  void walk(SemanticsNode node) {
    spoken.addAll([node.label, node.value, node.hint, node.tooltip]);
    node.visitChildren((child) {
      walk(child);
      return true;
    });
  }

  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) walk(root);
  }
  return (
    shown: [
      for (final text in tester.widgetList<RichText>(find.byType(RichText)))
        text.text.toPlainText(),
    ],
    spoken: [
      for (final text in spoken)
        if (text.isNotEmpty) text,
    ],
  );
}

/// Fails if the screen, top to bottom, shows or reads out any of [amounts],
/// or reads a hidden one as its dots instead of «Importe oculto». Needs
/// semantics on (`tester.ensureSemantics()`).
Future<void> expectAmountsHidden(
  WidgetTester tester,
  Set<String> amounts, {
  required String screen,
}) async {
  void check() {
    final (:shown, :spoken) = screenTexts(tester);
    for (final text in [...shown, ...spoken]) {
      for (final amount in amounts) {
        expect(
          text.contains(amount),
          isFalse,
          reason: '$screen shows $amount in «$text»',
        );
      }
    }
    for (final text in spoken) {
      expect(
        text.contains(QuoinFormat.hiddenMark),
        isFalse,
        reason: '$screen reads out the dots in «$text»',
      );
    }
  }

  check();
  final list = find.descendant(
    of: find.byType(QuoinPage).last,
    matching: verticalLists,
  );
  if (list.evaluate().isEmpty) return;
  for (var i = 0; i < 30; i++) {
    await tester.drag(list.first, const Offset(0, -400));
    await tester.pump();
    check();
  }
  await tester.pumpAndSettle();
  check();
}
