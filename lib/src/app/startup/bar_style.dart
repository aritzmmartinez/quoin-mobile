import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

const lastPlainAndroidSdk = 32;
const _plainBarDefine = bool.fromEnvironment('QUOIN_PLAIN_BAR');

const forcePlainBarAtStart = !kReleaseMode && _plainBarDefine;

class StartupEnvironment {
  const StartupEnvironment({required this.android, required this.androidSdk});

  final bool android;
  final int? androidSdk;
}

QuoinBarStyle chooseBarStyle({
  required bool android,
  required int? androidSdk,
  required bool forcePlain,
}) =>
    !forcePlain &&
        (!android || (androidSdk != null && androidSdk > lastPlainAndroidSdk))
    ? QuoinBarStyle.blur
    : QuoinBarStyle.plain;

final startupEnvironmentProvider = Provider<StartupEnvironment>(
  (ref) => const StartupEnvironment(android: false, androidSdk: null),
);

final forcePlainBarProvider = NotifierProvider<ForcePlainBar, bool>(
  ForcePlainBar.new,
);

class ForcePlainBar extends Notifier<bool> {
  @override
  bool build() => forcePlainBarAtStart;

  void set(bool on) => state = on;
}

final barStyleProvider = Provider<QuoinBarStyle>((ref) {
  final environment = ref.watch(startupEnvironmentProvider);
  return chooseBarStyle(
    android: environment.android,
    androidSdk: environment.androidSdk,
    forcePlain: ref.watch(forcePlainBarProvider),
  );
});
