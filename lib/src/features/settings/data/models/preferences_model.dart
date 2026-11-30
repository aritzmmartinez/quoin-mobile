import 'package:quoin/src/features/settings/domain/entities/preferences.dart';

class PreferencesModel {
  const PreferencesModel({
    this.theme,
    this.language,
    this.krakenPrices,
    this.amountsHidden,
    this.appLock,
    this.lockDelay,
  });

  final String? theme;
  final String? language;
  final bool? krakenPrices;
  final bool? amountsHidden;
  final bool? appLock;
  final String? lockDelay;

  Preferences toEntity() => Preferences(
    theme: ThemePreference.values.asNameMap()[theme] ?? ThemePreference.system,
    language:
        LanguagePreference.values.asNameMap()[language] ??
        LanguagePreference.system,
    krakenPrices: krakenPrices ?? false,
    amountsHidden: amountsHidden ?? false,
    appLock: appLock ?? false,
    lockDelay: LockDelay.values.asNameMap()[lockDelay] ?? LockDelay.oneMinute,
  );
}
