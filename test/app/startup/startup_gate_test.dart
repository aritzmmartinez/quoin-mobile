import 'dart:async';
import 'dart:ffi' show Abi;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/dependencies.dart';
import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/app/startup/error_report.dart';
import 'package:quoin/src/app/startup/startup.dart';
import 'package:quoin/src/app/startup/startup_gate.dart';
import 'package:quoin/src/features/settings/data/datasources/device_auth_datasource.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/presentation/widgets/lock_screen.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';

import '../../helpers.dart';
import 'startup_test.dart' show FakeDatabase, fakeSteps, memoryPreferences;

/// The phone's unlock, never answered.
class _Auth implements DeviceAuthDataSource {
  @override
  Future<bool> hasLock() async => true;

  @override
  Future<void> authenticate(UnlockPrompt prompt) => Completer<void>().future;
}

const _secret = 'SELECT amount FROM "Trade" WHERE amount = 1234.56';

void main() {
  var frames = 0;
  setUp(() {
    frames = 0;
    FlutterSecureStorage.setMockInitialValues({});
  });

  Widget app(StartupReady ready, [List<Override> extra = const []]) =>
      ProviderScope(
        overrides: [
          ...dependencies(
            ready.preferences,
            ready.database,
            ready.prices,
            ready.support,
          ),
          startupEnvironmentProvider.overrideWithValue(ready.environment),
          ...testOverrides(),
          ...extra,
        ],
        child: const QuoinApp(),
      );

  Future<void> gate(
    WidgetTester tester,
    StartupSteps steps, {
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      StartupGate(
        startup: Startup(steps),
        log: ErrorLog(),
        app: (ready) => app(ready, extra),
        showFirstFrame: () => frames += 1,
        package: () async => (version: '9.9.9', installer: 'play'),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  void inSpanish(WidgetTester tester) {
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  final retry = find.widgetWithText(FilledButton, 'Reintentar');
  final copy = find.text('Copiar detalles');

  testWidgets('a normal start goes straight to the app in one first frame', (
    tester,
  ) async {
    await gate(
      tester,
      fakeSteps(preferences: () => memoryPreferences({'locale': 'es'})),
    );
    await tester.pumpAndSettle();
    expect(find.byType(QuoinBottomBar), findsOneWidget);
    expect(frames, 1);
  });

  testWidgets('nothing is shown, and no frame let through, before the slow '
      'notice is due', (tester) async {
    final prefs = Completer<Never>();
    await gate(tester, fakeSteps(preferences: () => prefs.future));
    await tester.pump(const Duration(seconds: 2));
    expect(frames, 0);
    expect(find.byType(Text), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(frames, 1);
  });

  testWidgets('a slow database says it is still loading and offers nothing to '
      'cancel or retry', (tester) async {
    inSpanish(tester);
    final claim = Completer<void>();
    await gate(tester, fakeSteps(claimDevice: (_, _) => claim.future));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Abriendo tus datos…'), findsOneWidget);
    expect(find.byType(ButtonStyleButton), findsNothing);

    await tester.pump(const Duration(minutes: 5));
    expect(find.text('Abriendo tus datos…'), findsOneWidget, reason: 'waits');

    claim.complete();
    await tester.pumpAndSettle();
    expect(find.byType(QuoinBottomBar), findsOneWidget);
    expect(frames, 1);
  });

  testWidgets('a failure shows the error page in the system language', (
    tester,
  ) async {
    inSpanish(tester);
    await gate(
      tester,
      fakeSteps(preferences: () async => throw StateError('x')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Quoin no ha podido arrancar'), findsOneWidget);
    expect(retry, findsOneWidget);
    expect(copy, findsOneWidget);
    expect(frames, 1);
  });

  testWidgets('a failure after reading the preferences speaks the stored '
      'language', (tester) async {
    inSpanish(tester);
    await gate(
      tester,
      fakeSteps(
        preferences: () => memoryPreferences({'locale': 'en'}),
        claimDevice: (_, _) async => throw StateError('x'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Quoin couldn't start"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Copy details'), findsOneWidget);
  });

  testWidgets('the error page fits at 200 % text', (tester) async {
    inSpanish(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await gate(
      tester,
      fakeSteps(preferences: () async => throw StateError('x')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(copy, findsOneWidget);
  });

  testWidgets('retry closes the failed connection before opening another, '
      'then opens the app', (tester) async {
    inSpanish(tester);
    final events = <String>[];
    var opened = 0;
    await gate(
      tester,
      fakeSteps(
        openDatabase: () {
          opened += 1;
          events.add('open $opened');
          final n = opened;
          return FakeDatabase(onClose: () async => events.add('close $n'));
        },
        claimDevice: (_, _) async {
          if (opened == 1) throw StateError('x');
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(events, ['open 1', 'close 1', 'open 2']);
    expect(find.byType(QuoinBottomBar), findsOneWidget);
  });

  for (final (name, close) in <(String, Future<void> Function())>[
    ('throws', () async => throw StateError('busy')),
    ('never finishes', () => Completer<void>().future),
  ]) {
    testWidgets('when closing $name, retry asks to restart and never opens a '
        'second connection', (tester) async {
      inSpanish(tester);
      var opened = 0;
      await gate(
        tester,
        fakeSteps(
          openDatabase: () {
            opened += 1;
            return FakeDatabase(onClose: close);
          },
          claimDevice: (_, _) async => throw StateError('x'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Cierra Quoin y vuelve a abrirla'), findsOneWidget);
      expect(retry, findsNothing);
      expect(copy, findsOneWidget);
      expect(opened, 1);
    });
  }

  testWidgets('copy details puts only the closed fields on the clipboard', (
    tester,
  ) async {
    inSpanish(tester);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await gate(
      tester,
      fakeSteps(
        android: true,
        androidSdk: () async => 31,
        claimDevice: (_, _) async => throw StateError(_secret),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pump();
    expect(copied, contains('version: 9.9.9'));
    expect(copied, contains('android_api: 31'));
    expect(copied, contains('abi: ${Abi.current()}'));
    expect(copied, contains('installer: play'));
    expect(copied, contains('stage: database'));
    expect(copied, contains('type: StateError'));
    expect(copied, isNot(contains('1234.56')));
    expect(copied, isNot(contains('Trade')));
    expect(find.text('Detalles copiados'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('with the lock on, the app it hands over to opens locked and '
      'shows no data', (tester) async {
    inSpanish(tester);
    final stores = await sampleStores();
    await gate(
      tester,
      fakeSteps(
        preferences: () => memoryPreferences({'locale': 'es', 'appLock': true}),
        openDatabase: () => stores.database,
        openPrices: () => stores.prices,
      ),
      extra: [deviceAuthDataSourceProvider.overrideWithValue(_Auth())],
    );
    await tester.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.text('Patrimonio'), findsNothing);
    expect(find.byType(QuoinBottomBar), findsNothing);
  });

  testWidgets('an Android 12 start draws the plain bar', (tester) async {
    await gate(
      tester,
      fakeSteps(
        android: true,
        androidSdk: () async => 31,
        preferences: () => memoryPreferences({'locale': 'es'}),
      ),
    );
    await tester.pumpAndSettle();
    final bar = tester.widget<QuoinBottomBar>(find.byType(QuoinBottomBar));
    expect(bar.style, QuoinBarStyle.plain);
  });
}
