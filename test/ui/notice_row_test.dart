import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';
import 'package:quoin/src/ui/molecules/notice_row.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 360,
  double scale = 1,
}) {
  tester.view.physicalSize = Size(width * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: quoinDarkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(QuoinSpace.gutter),
            children: [child],
          ),
        ),
      ),
    ),
  );
}

final _box = find.byType(NoticeRow);
final _info = find.byType(QuoinIcon).first;
final _chevron = find.byType(QuoinIcon).last;

/// The notices the app shows, in both languages: short and long texts, short
/// and long actions.
List<(String, String, String)> _notices(Locale locale) {
  final l10n = lookupAppLocalizations(locale);
  final tag = locale.languageCode;
  return [
    ('$tag sample', l10n.sampleNotice, l10n.sampleClear),
    ('$tag unpriced', l10n.noticeUnpriced(2), l10n.noticeReview),
    ('$tag outside', l10n.noticeOutside(12), l10n.noticeReview),
    ('$tag kraken', l10n.krakenInvite, l10n.krakenTurnOn),
    ('$tag unclassified', l10n.portfolioUnclassified(3), l10n.categoryClassify),
  ];
}

void main() {
  final notices = [
    ..._notices(const Locale('es')),
    ..._notices(const Locale('en')),
  ];

  for (final (name, text, action) in notices) {
    testWidgets('$name: the action ends at the border, centred on the text', (
      tester,
    ) async {
      // The test font draws every glyph a full em wide, wider than Geist, so
      // a phone's 360 dp is a wider view here.
      await _pump(
        tester,
        NoticeRow(text: text, action: action, onTap: () {}),
        width: 420,
      );
      expect(tester.takeException(), isNull);
      final box = tester.getRect(_box);
      final message = tester.getRect(find.text(text));
      final label = tester.getRect(find.text(action));
      final chevron = tester.getRect(_chevron);

      // Beside the text, which runs up to the action.
      expect(label.left, greaterThan(message.right));
      expect(
        label.left - message.right,
        moreOrLessEquals(QuoinSpace.row, epsilon: 1),
      );
      expect(label.center.dy, moreOrLessEquals(message.center.dy));
      expect(chevron.center.dy, moreOrLessEquals(message.center.dy));
      expect(
        chevron.right,
        moreOrLessEquals(box.right - QuoinSpace.card + NoticeRow.endTrim),
      );
    });

    for (final (width, scale) in [(320.0, 2.0), (320.0, 1.0), (360.0, 2.0)]) {
      testWidgets('$name fits at $width dp and ${scale * 100} %', (
        tester,
      ) async {
        await _pump(
          tester,
          NoticeRow(text: text, action: action, onTap: () {}),
          width: width,
          scale: scale,
        );
        expect(tester.takeException(), isNull);
        final box = tester.getRect(_box);
        final message = tester.getRect(find.text(text));
        final label = tester.getRect(find.text(action));
        final chevron = tester.getRect(_chevron);
        expect(
          chevron.right,
          moreOrLessEquals(box.right - QuoinSpace.card + NoticeRow.endTrim),
        );
        expect(message.right, lessThanOrEqualTo(box.right - QuoinSpace.card));
        expect(label.left, greaterThanOrEqualTo(message.left));
        if (label.top >= message.bottom) {
          // Under the text, still at the end.
          expect(label.center.dy, moreOrLessEquals(chevron.center.dy));
        } else {
          expect(label.center.dy, moreOrLessEquals(message.center.dy));
        }
      });
    }
  }

  testWidgets('a long action drops under the text, at the end', (tester) async {
    const text = 'Estás viendo una cartera de ejemplo';
    const action = 'Borrar la cartera de ejemplo';
    await _pump(
      tester,
      NoticeRow(text: text, action: action, onTap: () {}),
      width: 320,
      scale: 2,
    );
    expect(tester.takeException(), isNull);
    final box = tester.getRect(_box);
    final message = tester.getRect(find.text(text));
    final label = tester.getRect(find.text(action));
    final chevron = tester.getRect(_chevron);
    expect(label.top, greaterThanOrEqualTo(message.bottom));
    expect(
      chevron.right,
      moreOrLessEquals(box.right - QuoinSpace.card + NoticeRow.endTrim),
    );
    // The text keeps the whole width, its end as far in as the chevron's.
    expect(message.right, moreOrLessEquals(box.right - QuoinSpace.card));
  });

  testWidgets('both inks sit the same distance from the border', (
    tester,
  ) async {
    await _pump(
      tester,
      NoticeRow(text: 'Aviso', action: 'Revisar', onTap: () {}),
    );
    final box = tester.getRect(_box);
    final info = tester.getRect(_info);
    final chevron = tester.getRect(_chevron);
    // The info circle's stroke starts 1.25 of 24 units into its box; the
    // chevron's ends 8.25 short of its box.
    final start = info.left + info.width * 1.25 / 24 - box.left;
    final end = box.right - (chevron.right - chevron.width * 8.25 / 24);
    expect(end, moreOrLessEquals(start));
  });

  testWidgets('the whole notice is one 48 dp target and grows no taller', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      NoticeRow(text: 'Aviso', action: 'Revisar', onTap: () => taps++),
    );
    final box = tester.getRect(_box);
    expect(box.height, greaterThanOrEqualTo(kMinInteractiveDimension));
    final message = tester.getRect(find.text('Aviso'));
    expect(
      box.height,
      lessThanOrEqualTo(
        max(kMinInteractiveDimension, message.height + 2 * QuoinSpace.m),
      ),
    );
    await tester.tap(find.text('Revisar'));
    await tester.tapAt(box.centerLeft + const Offset(4, 0));
    expect(taps, 2);
  });
}
