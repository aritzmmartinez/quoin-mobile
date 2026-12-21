import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/ui/organisms/quoin_sheet.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    late BuildContext host;
    await tester.pumpWidget(
      MaterialApp(
        theme: quoinDarkTheme,
        home: Builder(
          builder: (context) {
            host = context;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );
    unawaited(
      showQuoinSheet<void>(
        host,
        title: 'Hoja de prueba',
        body: (_) => const Text('Contenido'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  }

  final handle = find.semantics.byLabel('Dismiss');

  testWidgets('the screen reader closes the sheet from its handle', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(handle, findsOne);

    tester.semantics.tap(handle);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    semantics.dispose();
  });

  testWidgets('a tap on the handle closes the sheet', (tester) async {
    await open(tester);

    final sheet = tester.getRect(find.byType(BottomSheet));
    await tester.tapAt(Offset(sheet.center.dx, sheet.top + 24));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
