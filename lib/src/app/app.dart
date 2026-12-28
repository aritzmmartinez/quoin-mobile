import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/app/app_lock_gate.dart';
import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_names.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/features/settings/presentation/providers/settings_providers.dart';

Locale resolveQuoinLocale(Locale? locale, Iterable<Locale> supported) =>
    supported.firstWhere(
      (l) => l.languageCode == locale?.languageCode,
      orElse: () => const Locale('es'),
    );

class QuoinApp extends ConsumerWidget {
  const QuoinApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: quoinLightTheme,
      darkTheme: quoinDarkTheme,
      themeAnimationStyle: AnimationStyle.noAnimation,
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: resolveQuoinLocale,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: quoinOverlayStyle(Theme.of(context).brightness),
        child: AmountsHidden(
          hidden: ref.watch(amountsHiddenProvider),
          child: SampleNamesInLanguage(child: AppLockGate(child: child!)),
        ),
      ),
    );
  }
}
