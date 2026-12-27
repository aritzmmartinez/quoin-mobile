import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

void main() {
  group('chooseBarStyle', () {
    QuoinBarStyle choose({
      bool android = true,
      int? sdk,
      bool forcePlain = false,
    }) => chooseBarStyle(
      android: android,
      androidSdk: sdk,
      forcePlain: forcePlain,
    );

    test('Android 12L and earlier get the plain bar', () {
      for (final sdk in [26, 29, 31, 32]) {
        expect(choose(sdk: sdk), QuoinBarStyle.plain, reason: 'API $sdk');
      }
    });

    test('Android 13 and later get the blur', () {
      for (final sdk in [33, 34, 36]) {
        expect(choose(sdk: sdk), QuoinBarStyle.blur, reason: 'API $sdk');
      }
    });

    test('an Android that does not say its level is treated as old', () {
      expect(choose(sdk: null), QuoinBarStyle.plain);
    });

    test('other platforms get the blur without a level', () {
      expect(choose(android: false), QuoinBarStyle.blur);
    });

    test('the debug switch only ever turns it plain', () {
      expect(choose(sdk: 36, forcePlain: true), QuoinBarStyle.plain);
      expect(choose(sdk: 31, forcePlain: false), QuoinBarStyle.plain);
    });
  });

  ProviderContainer started({required int sdk}) {
    final container = ProviderContainer(
      overrides: [
        startupEnvironmentProvider.overrideWithValue(
          StartupEnvironment(android: true, androidSdk: sdk),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('the provider follows start-up and the debug switch', () {
    final container = started(sdk: 34);
    expect(container.read(barStyleProvider), QuoinBarStyle.blur);
    container.read(forcePlainBarProvider.notifier).set(true);
    expect(container.read(barStyleProvider), QuoinBarStyle.plain);
  });

  test('an Android 12 start gives the plain bar whatever the switch says', () {
    final container = started(sdk: 31);
    expect(container.read(barStyleProvider), QuoinBarStyle.plain);
  });
}
