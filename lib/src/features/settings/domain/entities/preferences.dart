enum ThemePreference { system, light, dark }

enum LanguagePreference { system, es, en }

enum LockDelay {
  immediate(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5));

  const LockDelay(this.duration);

  final Duration duration;
}

class Preferences {
  const Preferences({
    required this.theme,
    required this.language,
    required this.krakenPrices,
    required this.amountsHidden,
    required this.appLock,
    required this.lockDelay,
  });

  final ThemePreference theme;
  final LanguagePreference language;
  final bool krakenPrices;
  final bool amountsHidden;
  final bool appLock;
  final LockDelay lockDelay;
}
