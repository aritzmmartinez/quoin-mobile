import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/features/sync/presentation/widgets/conflict_card.dart';
import 'package:quoin_core/quoin_core.dart';

void main() {
  Future<void> show(WidgetTester tester, Locale locale, Object? local) =>
      tester.pumpWidget(
        MaterialApp(
          theme: quoinDarkTheme,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: ConflictCard(
              conflict: FieldConflict(
                entity: 'instrument',
                key: 'XX00TEST0001',
                field: 'thesis',
                local: local,
                incoming: null,
              ),
              names: const {'XX00TEST0001': 'Test World ETF'},
              choice: null,
              onChanged: (_) {},
            ),
          ),
        ),
      );

  testWidgets('a thesis is shown by its name, and none as no thesis', (
    tester,
  ) async {
    for (final (value, label) in [
      ('CORE', 'Núcleo'),
      ('CONVICTION', 'Convicción'),
      ('TACTICAL', 'Táctica'),
    ]) {
      await show(tester, const Locale('es'), value);
      expect(find.text('Este móvil: $label'), findsOneWidget, reason: value);
      expect(find.text('PC: Sin tesis'), findsOneWidget);
    }

    await show(tester, const Locale('en'), 'CONVICTION');
    expect(find.textContaining('Conviction'), findsOneWidget);
    expect(find.textContaining('No thesis'), findsOneWidget);
  });
}
