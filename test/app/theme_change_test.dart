import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/ui/molecules/quoin_segmented.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';

import '../helpers.dart';

const _tabs = ['Inicio', 'Cartera', 'Análisis', 'Ajustes'];

void main() {
  void system(WidgetTester tester, Brightness brightness) =>
      tester.platformDispatcher.platformBrightnessTestValue = brightness;

  Future<void> openWithTabsVisited(
    WidgetTester tester, {
    required String then,
  }) async {
    system(tester, Brightness.light);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, sample: true, prefs: {'locale': 'es'});
    for (final tab in [..._tabs, then]) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
  }

  void expectDark(WidgetTester tester) {
    final pages = find.byType(QuoinPage, skipOffstage: false);
    expect(pages, findsNWidgets(4), reason: 'the hidden tabs too');
    for (final page in tester.elementList(pages)) {
      expect(QuoinColors.of(page).bg, QuoinColors.dark.bg);
    }
    expect(SystemChrome.latestStyle, quoinOverlayStyle(Brightness.dark));
  }

  for (final tab in _tabs) {
    testWidgets('on $tab the system theme changes in one frame, with its bars, '
        'and no page is built after it', (tester) async {
      await openWithTabsVisited(tester, then: tab);
      system(tester, Brightness.dark);
      await tester.pump();
      expectDark(tester);

      final late = <String>{};
      debugOnRebuildDirtyWidget = (element, _) {
        var page = false;
        element.visitAncestorElements((ancestor) {
          final widget = ancestor.widget;
          // The control moves its own pill and labels, and an IconButton fades
          // by itself: neither is the page's.
          if (widget is QuoinSegmented || widget is IconButton) return false;
          return !(page = widget is QuoinPage);
        });
        if (page) {
          late.add('${element.widget.runtimeType}');
        }
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = null;
      expect(late, isEmpty);
    });
  }

  testWidgets('picking a theme in Settings changes it in one frame', (
    tester,
  ) async {
    await openWithTabsVisited(tester, then: 'Ajustes');
    await tester.tap(find.text('Oscuro'));
    await tester.pump();
    expectDark(tester);
    await tester.pumpAndSettle();
  });
}
