import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/features/tax/presentation/widgets/tax_scale_bar.dart';
import 'package:quoin_core/quoin_core.dart';

void main() {
  testWidgets("Bizkaia's nine rates are exact and shrink to one size", (
    tester,
  ) async {
    final scale = getTaxScale(Territory.bizkaia, 2026)!;
    await tester.pumpWidget(
      MaterialApp(
        theme: quoinDarkTheme,
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: TaxScaleBar(scale: scale, base: Dec.parse('100')),
          ),
        ),
      ),
    );

    const rates = ['19', '20', '22', '24', '25,5', '26', '26,5', '27', '28'];
    final heights = <double>{};
    for (final rate in rates) {
      final label = find.text('$rate\u00a0%');
      expect(label, findsOneWidget, reason: rate);
      final drawn = tester.getRect(label).height;
      expect(drawn, lessThan(tester.getSize(label).height), reason: rate);
      heights.add(double.parse(drawn.toStringAsFixed(3)));
    }
    expect(heights, hasLength(1));
  });
}
