import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/features/import/presentation/pages/import_page.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'helpers.dart';

Finder _pageTitle(String title) =>
    find.descendant(of: find.byType(QuoinPage), matching: find.text(title));

Finder _tab(String label) => find.descendant(
  of: find.byType(QuoinBottomBar),
  matching: find.text(label),
);

void main() {
  const tabs = {
    'es': ['Inicio', 'Cartera', 'Análisis', 'Ajustes'],
    'en': ['Home', 'Portfolio', 'Analysis', 'Settings'],
  };

  for (final MapEntry(key: locale, value: titles) in tabs.entries) {
    testWidgets('starts in $locale and every tab shows its title', (
      tester,
    ) async {
      await pumpApp(tester, prefs: {'locale': locale});

      expect(_pageTitle(titles.first), findsOneWidget);
      for (final title in [...titles.skip(1), titles.first]) {
        await tester.tap(_tab(title));
        await tester.pumpAndSettle();
        expect(_pageTitle(title), findsOneWidget);
      }
    });
  }

  testWidgets('falls back to Spanish for an unsupported system language', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(_pageTitle('Inicio'), findsOneWidget);
  });

  testWidgets('the add button opens the import screen', (tester) async {
    await pumpApp(tester, prefs: {'locale': 'es'});
    await tester.tap(find.byTooltip('Importar CSV'));
    await tester.pumpAndSettle();
    expect(find.byType(ImportPage), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('builds the ${mode.name} theme', (tester) async {
      await pumpApp(tester, prefs: {'themeMode': mode.name});
      final context = tester.element(find.byType(QuoinPage));
      final expected = mode == ThemeMode.light
          ? QuoinColors.light
          : QuoinColors.dark;
      expect(Theme.of(context).brightness.name, mode.name);
      expect(QuoinColors.of(context).bg, expected.bg);
    });
  }

  testWidgets('choosing a theme in Settings applies and stores it', (
    tester,
  ) async {
    final prefs = await pumpApp(
      tester,
      prefs: {'locale': 'es', 'themeMode': 'light'},
    );
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    expect(prefs.getString('themeMode'), 'dark');
    expect(
      Theme.of(tester.element(find.byType(QuoinPage))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('each theme option is focused, announced and picked alone', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final prefs = await pumpApp(
      tester,
      prefs: {'locale': 'es', 'themeMode': 'light'},
    );
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();

    final row = tester.getSemantics(find.text('Tema'));
    expect(row.label, 'Tema');
    SemanticsNode option(String label) => tester.getSemantics(
      find.descendant(of: find.byType(QuoinPage), matching: find.text(label)),
    );
    for (final (label, selected) in [
      ('Sistema', false),
      ('Claro', true),
      ('Oscuro', false),
    ]) {
      expect(option(label).id, isNot(row.id));
      expect(option(label).label, label);
      expect(
        option(label),
        isSemantics(
          isButton: true,
          isSelected: selected,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
    }

    tester.binding.pipelineOwner.semanticsOwner!.performAction(
      option('Oscuro').id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(prefs.getString('themeMode'), 'dark');
    expect(option('Oscuro'), isSemantics(isSelected: true));
    expect(option('Claro'), isSemantics(isSelected: false));
    semantics.dispose();
  });

  testWidgets('choosing a language in Settings applies and stores it', (
    tester,
  ) async {
    final prefs = await pumpApp(tester, prefs: {'locale': 'es'});
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(prefs.getString('locale'), 'en');
    expect(_pageTitle('Settings'), findsOneWidget);
  });

  testWidgets('choosing a tax residence in Settings stores it with its mark', (
    tester,
  ) async {
    final database = memoryDatabase();
    addTearDown(database.close);
    await pumpApp(tester, prefs: {'locale': 'es'}, database: database);
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    final row = find.text('Residencia fiscal');
    await tester.scrollUntilVisible(row, 200, scrollable: verticalLists.first);
    expect(find.text('Bizkaia'), findsOneWidget);

    await tapInList(tester, row);
    expect(
      find.text(
        'La deducción por rentas obtenidas en Ceuta y Melilla no se '
        'calcula.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Canarias'));
    await tester.pumpAndSettle();

    final stored = await database.select(database.settings).getSingle();
    expect(stored.residence, 'canarias');
    expect(stored.residenceHlc, isNotNull);
    expect(find.text('Canarias'), findsOneWidget);
  });

  testWidgets('a preference that fails to save warns and still applies', (
    tester,
  ) async {
    await pumpApp(tester, store: _ReadOnlyStore({'locale': 'es'}));
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    expect(find.text('No se ha podido guardar el ajuste'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(QuoinPage))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('the debug component gallery opens from Settings', (
    tester,
  ) async {
    await pumpApp(tester, prefs: {'locale': 'es'});
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    // To the end of the list, so the row sits clear of the bar.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galería de componentes'));
    await tester.pumpAndSettle();
    expect(_pageTitle('Galería de componentes'), findsOneWidget);
    expect(find.byType(QuoinBottomBar), findsOneWidget);
  });
}

final class _ReadOnlyStore extends InMemorySharedPreferencesAsync {
  _ReadOnlyStore(super.data) : super.withData();

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async => throw Exception('read-only');

  @override
  Future<bool> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async => throw Exception('read-only');
}
