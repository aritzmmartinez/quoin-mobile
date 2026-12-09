import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/settings/data/datasources/device_auth_datasource.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/features/settings/presentation/widgets/lock_screen.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/import/domain/entities/import_batch.dart';
import 'package:quoin/src/features/import/domain/usecases/pick_import_file.dart';
import 'package:quoin/src/features/import/presentation/providers/import_providers.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';

import '../../helpers.dart';

class _Auth implements DeviceAuthDataSource {
  var lock = true;
  final asks = <Completer<void>>[];
  UnlockPrompt? prompt;

  @override
  Future<bool> hasLock() async => lock;

  @override
  Future<void> authenticate(UnlockPrompt prompt) {
    this.prompt = prompt;
    final ask = Completer<void>();
    asks.add(ask);
    return ask.future;
  }
}

const DeviceAuthException? _passes = null;

class _Pick implements PickImportFile {
  _Pick(this.shown);

  final Future<void> Function() shown;

  @override
  Future<Result<ImportFile?>> call() async {
    await shown();
    return const Ok(null);
  }
}

const _cancelled = DeviceAuthException(DeviceAuthProblem.cancelled);
const _lockedOut = DeviceAuthException(DeviceAuthProblem.lockedOut);
const _broken = DeviceAuthException(DeviceAuthProblem.other);

void main() {
  late _Auth auth;
  late DateTime clock;

  setUp(() {
    auth = _Auth();
    clock = testNow;
  });

  Future<SharedPreferencesWithCache> start(
    WidgetTester tester, {
    bool lock = true,
    String? delay,
    List<Override> overrides = const [],
  }) => pumpApp(
    tester,
    prefs: {'locale': 'es', 'appLock': lock, 'lockDelay': ?delay},
    sample: true,
    now: () => clock,
    overrides: [
      deviceAuthDataSourceProvider.overrideWithValue(auth),
      ...overrides,
    ],
  );

  Future<void> answer(WidgetTester tester, DeviceAuthException? error) async {
    final ask = auth.asks.last;
    error == null ? ask.complete() : ask.completeError(error);
    await tester.pumpAndSettle();
  }

  Future<void> leave(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester, Duration away) async {
    clock = clock.add(away);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  final content = find.text('Patrimonio');
  final unlock = find.widgetWithText(FilledButton, 'Desbloquear');

  testWidgets('a cold start covers the content from the first frame and asks '
      'once', (tester) async {
    await start(tester);

    expect(find.byType(LockScreen), findsOneWidget);
    expect(content, findsNothing, reason: 'not painted under the lock');
    expect(auth.asks, hasLength(1));
    expect(auth.prompt!.title, 'Desbloquear Quoin');

    await answer(tester, _passes);
    expect(find.byType(LockScreen), findsNothing);
    expect(content, findsOneWidget);
  });

  testWidgets('off, nothing covers the app and the phone is never asked', (
    tester,
  ) async {
    await start(tester, lock: false);
    await leave(tester);
    await comeBack(tester, const Duration(hours: 1));
    expect(find.byType(LockScreen), findsNothing);
    expect(auth.asks, isEmpty);
  });

  testWidgets('back before the delay, the cover goes without asking; after '
      'it, the phone asks', (tester) async {
    await start(tester);
    await answer(tester, _passes);

    await leave(tester);
    expect(find.byType(LockScreen), findsOneWidget, reason: 'covered at once');
    expect(unlock, findsNothing, reason: 'a cover, not yet a lock');
    expect(content, findsNothing);

    await comeBack(tester, const Duration(seconds: 59));
    expect(find.byType(LockScreen), findsNothing);
    expect(auth.asks, hasLength(1));

    await leave(tester);
    await comeBack(tester, const Duration(minutes: 1));
    expect(auth.asks, hasLength(2));
    expect(content, findsNothing);
    await answer(tester, _passes);
    expect(content, findsOneWidget);
  });

  testWidgets('immediate asks on every return', (tester) async {
    await start(tester, delay: 'immediate');
    await answer(tester, _passes);
    await leave(tester);
    await comeBack(tester, const Duration(seconds: 1));
    expect(auth.asks, hasLength(2));
  });

  group("a screen of the app's own is not leaving it", () {
    late Completer<void> shown;
    tearDown(() => whileScanning = null);

    _Pick picker() {
      shown = Completer<void>();
      return _Pick(() => shown.future);
    }

    // Only the app's background: no portfolio and no lock screen either.
    void expectVeiled() {
      expect(content, findsNothing);
      expect(find.byType(LockScreen), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == QuoinColors.light.bg,
        ),
        findsOneWidget,
      );
    }

    void pick(WidgetTester tester) {
      final scope = ProviderScope.containerOf(
        tester.element(find.byType(QuoinApp)),
      );
      scope.listen(importFlowProvider, (_, _) {});
      scope.read(importFlowProvider.notifier).pick().ignore();
    }

    for (final resultFirst in [false, true]) {
      testWidgets('with «Immediately», importing asks nothing '
          '(the file ${resultFirst ? 'before' : 'after'} the app resumes)', (
        tester,
      ) async {
        final pickFile = picker();
        await start(
          tester,
          delay: 'immediate',
          overrides: [pickImportFileProvider.overrideWithValue(pickFile)],
        );
        await answer(tester, _passes);

        pick(tester);
        await tester.pump();
        await leave(tester);
        expectVeiled();
        if (resultFirst) {
          shown.complete();
          await tester.pump();
          await comeBack(tester, const Duration(seconds: 40));
        } else {
          await comeBack(tester, const Duration(seconds: 40));
          shown.complete();
          await tester.pumpAndSettle();
        }
        expect(auth.asks, hasLength(1));
        expect(find.byType(LockScreen), findsNothing);
        expect(content, findsOneWidget, reason: 'the veil lifts at once');

        await leave(tester);
        await comeBack(tester, const Duration(seconds: 1));
        expect(auth.asks, hasLength(2), reason: 'leaving for real still asks');
      });
    }

    testWidgets('with «Immediately», scanning the QR asks nothing', (
      tester,
    ) async {
      shown = Completer<void>();
      whileScanning = () => shown.future;
      await start(tester, delay: 'immediate');
      await answer(tester, _passes);
      ProviderScope.containerOf(tester.element(find.byType(QuoinApp)))
          .read(routerProvider)
          .push<void>(Routes.pair)
          .ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escanear el código'));
      await tester.pump();
      await leave(tester);
      expectVeiled();
      await comeBack(tester, const Duration(seconds: 20));
      shown.complete();
      await tester.pumpAndSettle();
      expect(scannedWith, isNotNull);
      expect(auth.asks, hasLength(1));
      expect(find.byType(LockScreen), findsNothing);
    });

    testWidgets('away longer than five minutes, it asks: the user may have '
        'gone elsewhere from the picker', (tester) async {
      final pickFile = picker();
      await start(
        tester,
        overrides: [pickImportFileProvider.overrideWithValue(pickFile)],
      );
      await answer(tester, _passes);
      pick(tester);
      await tester.pump();
      await leave(tester);
      expectVeiled();
      await comeBack(tester, const Duration(minutes: 5));
      expect(content, findsNothing, reason: 'never a frame of the portfolio');
      expect(find.byType(LockScreen), findsOneWidget);
      shown.complete();
      await tester.pumpAndSettle();
      expect(auth.asks, hasLength(2));
      expect(content, findsNothing);
    });
  });

  testWidgets('inactive, as under the phone\'s prompt or the shade, covers '
      'nothing', (tester) async {
    await start(tester);
    await answer(tester, _passes);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(content, findsOneWidget);
    expect(auth.asks, hasLength(1));
  });

  testWidgets('leaving for the PIN screen while asking is not leaving', (
    tester,
  ) async {
    await start(tester, delay: 'immediate');
    await leave(tester);
    await comeBack(tester, const Duration(minutes: 3));
    expect(auth.asks, hasLength(1), reason: 'no second prompt over the first');
    await answer(tester, _passes);
    expect(content, findsOneWidget);
  });

  testWidgets('a cancel leaves the button and never asks again by itself', (
    tester,
  ) async {
    await start(tester);
    await answer(tester, _cancelled);
    expect(unlock, findsOneWidget);
    expect(find.text('Quoin está bloqueado'), findsOneWidget);
    expect(auth.asks, hasLength(1));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(auth.asks, hasLength(1));

    await tester.tap(unlock);
    await tester.pumpAndSettle();
    expect(auth.asks, hasLength(2));
    await answer(tester, _passes);
    expect(content, findsOneWidget);
  });

  testWidgets('a failure says why and keeps the button', (tester) async {
    await start(tester);
    await answer(tester, _lockedOut);
    expect(find.textContaining('Demasiados intentos'), findsOneWidget);
    expect(unlock, findsOneWidget);
    expect(content, findsNothing);

    await tester.tap(unlock);
    await answer(tester, _broken);
    expect(find.textContaining('No se ha podido abrir'), findsOneWidget);
  });

  testWidgets('a phone whose lock was removed lets the user in, turns the '
      'app\'s off and says so', (tester) async {
    auth.lock = false;
    final prefs = await start(tester);
    expect(content, findsOneWidget);
    expect(find.text('Bloqueo desactivado'), findsOneWidget);
    expect(prefs.getBool('appLock'), isFalse);
    expect(auth.asks, isEmpty);
  });

  Future<void> openPrivacy(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(QuoinBottomBar),
        matching: find.text('Ajustes'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Bloquear Quoin'),
      200,
      scrollable: verticalLists.first,
    );
    unawaited(
      Scrollable.ensureVisible(
        tester.element(find.text('Bloquear Quoin')),
        alignment: 0.5,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('turning the lock on asks the phone first; without a lock it '
      'cannot, and says why', (tester) async {
    auth.lock = false;
    final prefs = await start(tester, lock: false);
    await openPrivacy(tester);
    final lockRow = find.text('Bloquear Quoin');
    await tapInList(tester, lockRow);
    expect(find.text('Tu móvil no tiene bloqueo'), findsOneWidget);
    expect(prefs.getBool('appLock'), isNot(isTrue));
    expect(find.text('Pedirlo al volver tras'), findsNothing);

    auth.lock = true;
    await tapInList(tester, lockRow);
    expect(auth.asks, hasLength(1));
    expect(prefs.getBool('appLock'), isNot(isTrue), reason: 'not before yes');
    await answer(tester, _passes);
    expect(prefs.getBool('appLock'), isTrue);
    await tapInList(tester, find.text('Pedirlo al volver tras'));
    await tester.tap(find.text('5 min'));
    await tester.pumpAndSettle();
    expect(prefs.getString('lockDelay'), 'fiveMinutes');
    expect(find.text('5 min'), findsOneWidget);
  });

  testWidgets('privacy sits in Settings as switches; hiding amounts hides '
      'them at once', (tester) async {
    await start(tester, lock: false);
    await openPrivacy(tester);
    final row = find.ancestor(
      of: find.text('Ocultar importes'),
      matching: find.byWidgetPredicate((w) => w is Semantics),
    );
    expect(
      tester.getSemantics(row.first),
      matchesSemantics(
        label:
            'Ocultar importes\nValores, costes, resultados y '
            'participaciones. Los precios y los porcentajes se ven.',
        isToggled: false,
        hasToggledState: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    await tapInList(tester, find.text('Ocultar importes'));

    final scope = ProviderScope.containerOf(
      tester.element(find.byType(QuoinApp)),
    );
    expect(scope.read(amountsHiddenProvider), isTrue);
    expect(find.text('Pedirlo al volver tras'), findsNothing);
    unawaited(
      scope
          .read(appLockSettingsProvider.notifier)
          .turnOn(
            const UnlockPrompt(title: '', hint: '', reason: '', cancel: ''),
          ),
    );
    await tester.pump();
    await answer(tester, _passes);
    expect(find.text('Pedirlo al volver tras'), findsOneWidget);
    expect(find.text('1 min'), findsOneWidget);
  });

  testWidgets('at 200 % the lock screen and the privacy rows fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await start(tester);
    await answer(tester, _lockedOut);
    expect(find.textContaining('Demasiados intentos'), findsOneWidget);
    await tester.tap(unlock);
    await answer(tester, _passes);

    await openPrivacy(tester);
    expect(find.text('Pedirlo al volver tras'), findsOneWidget);
  });
}
