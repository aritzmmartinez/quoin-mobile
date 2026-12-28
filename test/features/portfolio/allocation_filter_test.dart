import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/portfolio_view.dart';
import 'package:quoin/src/ui/atoms/pressable.dart';
import 'package:quoin/src/ui/atoms/quoin_chip.dart';
import 'package:quoin/src/ui/molecules/allocation_bar.dart';
import 'package:quoin/src/ui/molecules/position_row.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';
import 'package:quoin_core/quoin_core.dart';

import '../../helpers.dart';

void _phone(WidgetTester tester, {double text = 1}) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

PortfolioOverview _overview(WidgetTester tester) =>
    (ProviderScope.containerOf(tester.element(find.byType(QuoinApp)))
                .read(portfolioOverviewProvider)
                .requireValue
            as Ok<PortfolioOverview>)
        .value;

Finder _tab(String label) => find.descendant(
  of: find.byType(QuoinBottomBar),
  matching: find.text(label),
);

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(_tab(label));
  await tester.pumpAndSettle();
}

Finder _row(String label) =>
    find.descendant(of: find.byType(AllocationBar), matching: find.text(label));

Future<void> _show(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: verticalLists.first,
    );
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> _tapRow(WidgetTester tester, String label) async {
  await _show(tester, _row(label));
  await tester.tap(_row(label));
  await tester.pumpAndSettle();
}

QuoinChip _selected(WidgetTester tester) => tester
    .widgetList<QuoinChip>(find.byType(QuoinChip))
    .singleWhere((c) => !c.mono && c.selected);

/// The selected chip, whole, on screen and above the bottom bar.
void _expectChipInView(WidgetTester tester, String label) {
  expect(_selected(tester).label, label);
  final chip = tester.getRect(find.widgetWithText(QuoinChip, label));
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  expect(chip.left, greaterThanOrEqualTo(0), reason: label);
  if (chip.width <= screen.width - 2 * QuoinSpace.gutter) {
    expect(chip.right, lessThanOrEqualTo(screen.width), reason: label);
  }
  expect(chip.top, greaterThanOrEqualTo(0), reason: label);
  expect(
    chip.bottom,
    lessThanOrEqualTo(tester.getTopLeft(find.byType(QuoinBottomBar)).dy),
    reason: label,
  );
}

void main() {
  for (final (locale, home) in [('es', 'Inicio'), ('en', 'Home')]) {
    for (final text in [1.0, 2.0]) {
      testWidgets('each category opens Cartera on the positions its share '
          'counts, its chip in view ($locale, text x$text)', (tester) async {
        _phone(tester, text: text);
        await pumpApp(tester, prefs: {'locale': locale}, sample: true);
        final l10n = lookupAppLocalizations(Locale(locale));
        final overview = _overview(tester);
        Money worth(Holding h) => h.value.marketValue ?? h.position.costBasis;
        final total = overview.holdings.fold(
          Money.zero,
          (sum, h) => sum.add(worth(h)),
        );
        expect(
          overview.allocation.map((s) => s.category),
          contains(otherCategory),
        );
        expect(overview.holdings.any((h) => !h.isPriced), isTrue);

        for (final slice in overview.allocation) {
          final label = categoryLabel(l10n, slice.category);
          await _tapRow(tester, label);
          _expectChipInView(tester, label);

          final names = [
            for (final row in tester.widgetList<PositionRow>(
              find.descendant(
                of: find.byType(PortfolioPage),
                matching: find.byType(PositionRow, skipOffstage: false),
              ),
            ))
              row.name,
          ];
          final shown = [
            for (final h in overview.holdings)
              if (names.contains(h.name)) h,
          ];
          expect(names, hasLength(shown.length));
          expect(shown.map((h) => h.category).toSet(), {slice.category});
          expect(
            ratio(shown.map(worth).reduce((a, b) => a.add(b)), total),
            slice.weight,
            reason: label,
          );
          await _openTab(tester, home);
        }
      });
    }
  }

  testWidgets('a row is a 48 dp button read as category and share, and the '
      'strip says nothing twice', (tester) async {
    _phone(tester);
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await _show(tester, _row('Cripto'));
    final rows = find.descendant(
      of: find.byType(AllocationBar),
      matching: find.byType(InkWell),
    );
    expect(rows, findsNWidgets(_overview(tester).allocation.length));
    for (final row in rows.evaluate()) {
      expect(row.size!.height, greaterThanOrEqualTo(48));
    }
    final spoken = find.semantics.byLabel(RegExp(r'^Cripto, \d+\s%$'));
    expect(spoken, findsOne);
    expect(
      tester.getSemantics(
        find.ancestor(of: _row('Cripto'), matching: rows).first,
      ),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('a stretch of the strip opens its category too', (tester) async {
    _phone(tester);
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await _show(tester, find.byType(AllocationBar));
    final strip = find.descendant(
      of: find.byType(AllocationBar),
      matching: find.byType(Pressable),
    );
    // Unclassified is drawn last, whatever its share.
    await tester.tap(strip.last);
    await tester.pumpAndSettle();
    _expectChipInView(tester, 'Sin clasificar');
  });

  group('no way back to Cartera brings the old filter', () {
    for (final (name, leave, back)
        in <(String, String, Future<void> Function(WidgetTester))>[
          ('from the bar', 'Inicio', (t) => _openTab(t, 'Cartera')),
          (
            'from the bar, by another tab',
            'Ajustes',
            (t) => _openTab(t, 'Cartera'),
          ),
          (
            'by «Ver cartera»',
            'Inicio',
            (t) async {
              await _show(t, find.text('Ver cartera'));
              await t.tap(find.text('Ver cartera'));
              await t.pumpAndSettle();
            },
          ),
          (
            'by swiping',
            'Inicio',
            (t) async {
              await t.drag(find.byType(PageView).first, const Offset(-300, 0));
              await t.pumpAndSettle();
            },
          ),
        ]) {
      testWidgets(name, (tester) async {
        _phone(tester);
        await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
        await _tapRow(tester, 'Cripto');
        expect(_selected(tester).label, 'Cripto');
        await _openTab(tester, leave);
        await back(tester);
        _expectChipInView(tester, 'Todas');
      });
    }

    testWidgets('nor one frame of it', (tester) async {
      _phone(tester);
      await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
      await _tapRow(tester, 'Cripto');
      await _openTab(tester, 'Inicio');
      await tester.tap(_tab('Cartera'));
      await tester.pump();
      expect(_selected(tester).label, 'Todas');
    });
  });

  testWidgets('opening a position keeps the filter, and back from the tab '
      'leaves as from any other', (tester) async {
    _phone(tester);
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await _tapRow(tester, 'Cripto');
    final router = GoRouter.of(tester.element(find.byType(PositionRow).first));
    expect(router.state.uri.path, Routes.portfolio);
    expect(router.canPop(), isFalse, reason: 'as when the bar opens it');
    await tester.tap(find.byType(PositionRow).first);
    await tester.pumpAndSettle();
    expect(router.canPop(), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectChipInView(tester, 'Cripto');
  });

  testWidgets('with Cartera scrolled down, the same category picked there '
      'before still arrives with its chip in view', (tester) async {
    _phone(tester);
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await _openTab(tester, 'Cartera');
    await tester.tap(find.widgetWithText(QuoinChip, 'Todas'));
    await _show(tester, find.widgetWithText(QuoinChip, 'Cripto'));
    await tester.tap(find.widgetWithText(QuoinChip, 'Cripto'));
    await tester.pumpAndSettle();
    await _openTab(tester, 'Inicio');
    await _openTab(tester, 'Cartera');
    await tester.drag(verticalLists.first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    await _openTab(tester, 'Inicio');
    await _tapRow(tester, 'Cripto');
    _expectChipInView(tester, 'Cripto');
  });

  testWidgets('a chip tapped in Cartera does not move the page', (
    tester,
  ) async {
    _phone(tester, text: 2);
    await pumpApp(tester, prefs: {'locale': 'es'}, sample: true);
    await _openTab(tester, 'Cartera');
    await tester.drag(verticalLists.first, const Offset(0, -60));
    await tester.pumpAndSettle();
    final chip = find.byType(QuoinChip).at(1);
    final before = tester.getTopLeft(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(chip), before);
  });
}
