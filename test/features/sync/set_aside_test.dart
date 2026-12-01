import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/features/sync/domain/entities/pairing.dart';
import 'package:quoin/src/features/sync/domain/entities/sync_outcome.dart';
import 'package:quoin/src/features/sync/presentation/pages/sync_page.dart';
import 'package:quoin/src/features/sync/presentation/widgets/set_aside_card.dart';
import 'package:quoin_core/quoin_core.dart';

LedgerRecord deposit(String id, String amount, {String? note}) => LedgerRecord(
  source: 'TR_CSV',
  externalId: id,
  ts: '2026-02-03T10:00:00.000Z',
  type: 'DEPOSIT',
  grossAmount: amount,
  currency: 'EUR',
  originalAmount: amount,
  originalCurrency: 'EUR',
  account: 'trade-republic',
  note: note,
);

SetAsideOperation operation(String id) => SetAsideOperation(
  operation: 'TR_CSV::$id',
  instrument: null,
  rows: [
    SetAsideVersion(
      fields: const ['grossAmount'],
      local: deposit(id, '100'),
      incoming: deposit(id, '105'),
    ),
  ],
);

Pairing pairing(String sha) => Pairing(
  endpoint: SyncEndpoint(host: 'pc.test', port: 3443, sha256: sha),
  pcName: 'PC L',
  token: 't',
  pairedAt: DateTime.utc(2026),
);

void main() {
  group('pruneChoices', () {
    test('keeps only the choices the state just read still asks for', () {
      final choices = {
        'a': {
          'ledger:TR_CSV::d-1': Resolution.take,
          'ledger:TR_CSV::gone': Resolution.keep,
          'settings:residence': Resolution.keep,
        },
        'b': {
          'ledger:TR_CSV::d-2': Resolution.keep,
          'settings:residence': Resolution.take,
        },
        'c': {'ledger:TR_CSV::d-3': Resolution.keep},
      };
      pruneChoices(
        choices,
        SyncPass(
          pcs: [
            PcSync(
              pairing('a'),
              Ok(
                SyncDone(
                  toPhone: const SyncDetail(),
                  toPc: const SyncDetail(),
                  operations: [operation('d-1')],
                ),
              ),
            ),
            PcSync(
              pairing('b'),
              Ok(
                SyncConflicts(
                  conflicts: const [
                    FieldConflict(
                      entity: 'settings',
                      key: 'settings',
                      field: 'residence',
                      local: 'bizkaia',
                      incoming: 'common',
                    ),
                  ],
                  setAside: const Cut.empty(),
                  operations: [operation('d-2')],
                ),
              ),
            ),
            PcSync(pairing('c'), const Err(PcUnreachableFailure())),
          ],
        ),
      );

      expect(choices, {
        'a': {'ledger:TR_CSV::d-1': Resolution.take},
        'b': {
          'ledger:TR_CSV::d-2': Resolution.keep,
          'settings:residence': Resolution.take,
        },
        'c': <String, Resolution>{},
      });
    });
  });

  group('SetAsideCard', () {
    Future<void> show(
      WidgetTester tester, {
      bool hidden = false,
      ValueChanged<Resolution>? onChanged,
    }) => tester.pumpWidget(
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
        home: AmountsHidden(
          hidden: hidden,
          child: Scaffold(
            body: SingleChildScrollView(
              child: SetAsideCard(
                operation: SetAsideOperation(
                  operation: 'TR_CSV::d-1',
                  instrument: null,
                  rows: [
                    SetAsideVersion(
                      fields: const ['grossAmount', 'originalAmount', 'note'],
                      local: deposit('d-1', '100', note: 'mine'),
                      incoming: deposit('d-1', '105', note: 'theirs'),
                    ),
                  ],
                ),
                pcName: 'PC L',
                choice: null,
                onChanged: onChanged ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('shows both versions side by side, what differs marked', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester);

      expect(find.text('Este móvil'), findsOneWidget);
      expect(find.text('PC L'), findsOneWidget);
      expect(find.textContaining('100,00'), findsOneWidget);
      expect(find.textContaining('105,00'), findsOneWidget);
      expect(find.text('mine'), findsOneWidget);
      // The original amount only repeats the amount: not shown twice.
      expect(find.textContaining('100'), findsOneWidget);
      expect(find.text('theirs'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('difiere')), findsNWidgets(2));
      String? family(Finder f) =>
          tester.widget<Text>(f.first).style?.fontFamily;
      expect(family(find.textContaining('100,00')), 'GeistMono');
      expect(family(find.text('mine')), isNot('GeistMono'));
      expect(family(find.textContaining('2026')), isNot('GeistMono'));
      semantics.dispose();
    });

    testWidgets('names the PC on the choice that takes its version', (
      tester,
    ) async {
      Resolution? chosen;
      await show(tester, onChanged: (r) => chosen = r);

      expect(find.text('Mantener la del móvil'), findsOneWidget);
      await tester.tap(find.text('Tomar la de “PC L”'));
      expect(chosen, Resolution.take);
    });

    testWidgets('hides the amounts when amounts are hidden', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester, hidden: true);

      expect(find.textContaining('100,00'), findsNothing);
      expect(find.textContaining('105,00'), findsNothing);
      expect(find.text(QuoinFormat.hiddenMark), findsNWidgets(2));
      expect(
        find.bySemanticsLabel(RegExp(QuoinFormat.hiddenMark)),
        findsNothing,
      );
      expect(find.bySemanticsLabel(RegExp('Importe oculto')), findsOneWidget);
      semantics.dispose();
    });
  });
}
