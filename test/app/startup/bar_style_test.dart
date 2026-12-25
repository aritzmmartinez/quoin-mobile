import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

void main() {
  group('chooseBarStyle', () {
    QuoinBarStyle choose({
      bool android = true,
      int? sdk,
      bool glassReady = true,
      bool forcePlain = false,
    }) => chooseBarStyle(
      android: android,
      androidSdk: sdk,
      glassReady: glassReady,
      forcePlain: forcePlain,
    );

    test('Android 12L and earlier get the plain bar', () {
      for (final sdk in [26, 29, 31, 32]) {
        expect(choose(sdk: sdk), QuoinBarStyle.plain, reason: 'API $sdk');
      }
    });

    test('Android 13 and later get glass', () {
      for (final sdk in [33, 34, 36]) {
        expect(choose(sdk: sdk), QuoinBarStyle.glass, reason: 'API $sdk');
      }
    });

    test('an Android that does not say its level is treated as old', () {
      expect(choose(sdk: null), QuoinBarStyle.plain);
    });

    test('other platforms get glass without a level', () {
      expect(choose(android: false), QuoinBarStyle.glass);
    });

    test('glass that did not initialise falls back to plain', () {
      expect(choose(sdk: 36, glassReady: false), QuoinBarStyle.plain);
      expect(choose(android: false, glassReady: false), QuoinBarStyle.plain);
    });

    test('the debug switch only ever turns it plain', () {
      expect(choose(sdk: 36, forcePlain: true), QuoinBarStyle.plain);
      expect(choose(sdk: 31, forcePlain: false), QuoinBarStyle.plain);
    });
  });

  test('canUseShaders agrees with the choice when glass is ready', () {
    for (final sdk in [null, 31, 32, 33, 36]) {
      expect(
        canUseShaders(android: true, androidSdk: sdk),
        chooseBarStyle(
              android: true,
              androidSdk: sdk,
              glassReady: true,
              forcePlain: false,
            ) ==
            QuoinBarStyle.glass,
      );
    }
  });

  test('the provider follows start-up and the debug switch', () {
    final container = ProviderContainer(
      overrides: [
        startupEnvironmentProvider.overrideWithValue(
          const StartupEnvironment(
            android: true,
            androidSdk: 34,
            glassReady: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(barStyleProvider), QuoinBarStyle.glass);
    container.read(forcePlainBarProvider.notifier).set(true);
    expect(container.read(barStyleProvider), QuoinBarStyle.plain);
  });

  test('an Android 12 start gives the plain bar whatever the switch says', () {
    final container = ProviderContainer(
      overrides: [
        startupEnvironmentProvider.overrideWithValue(
          const StartupEnvironment(
            android: true,
            androidSdk: 31,
            glassReady: false,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(barStyleProvider), QuoinBarStyle.plain);
  });
}
