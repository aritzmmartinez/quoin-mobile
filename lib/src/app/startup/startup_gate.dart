import 'dart:async';
import 'dart:ffi' show Abi;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/startup/error_report.dart';
import 'package:quoin/src/app/startup/startup.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:quoin/src/ui/atoms/quoin_mark.dart';
import 'package:quoin/src/ui/molecules/empty_state.dart';
import 'package:quoin/src/ui/organisms/quoin_toast.dart';

typedef InstalledPackage = ({String? version, String? installer});

Future<InstalledPackage> _installedPackage() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return (
      version: info.version,
      installer: installerLabel(info.installerStore),
    );
  } on Object {
    return (version: null, installer: null);
  }
}

/// Runs [Startup] and shows what it ends in: the app, or a page of its own if
/// it fails or is slow. It never shows portfolio data: the app it hands over
/// to opens behind its own lock.
///
/// The first frame waits ([showFirstFrame]) until there is something to show,
/// so the native splash goes straight to the app with nothing in between.
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.startup,
    required this.log,
    required this.app,
    required this.showFirstFrame,
    this.package = _installedPackage,
    this.slowAfter = const Duration(seconds: 3),
  });

  final Startup startup;
  final ErrorLog log;
  final Widget Function(StartupReady ready) app;
  final VoidCallback showFirstFrame;
  final Future<InstalledPackage> Function() package;
  final Duration slowAfter;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

sealed class _Phase {
  const _Phase();
}

final class _Starting extends _Phase {
  const _Starting({required this.slow});

  final bool slow;
}

final class _Failed extends _Phase {
  const _Failed(this.result, {this.retrying = false});

  final StartupFailed result;
  final bool retrying;
}

final class _RestartNeeded extends _Phase {
  const _RestartNeeded(this.result);

  final StartupFailed result;
}

final class _Ready extends _Phase {
  const _Ready(this.result);

  final StartupReady result;
}

class _StartupGateState extends State<StartupGate> {
  _Phase _phase = const _Starting(slow: false);
  var _frameShown = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final slow = Timer(widget.slowAfter, () {
      if (_phase case _Starting(slow: false)) {
        _show(const _Starting(slow: true));
      }
    });
    final result = await widget.startup.run();
    slow.cancel();
    _show(switch (result) {
      final StartupReady ready => _Ready(ready),
      final StartupFailed failed => _Failed(failed),
    });
  }

  void _show(_Phase phase) {
    if (!mounted) return;
    setState(() => _phase = phase);
    if (_frameShown) return;
    _frameShown = true;
    widget.showFirstFrame();
  }

  Future<void> _retry(StartupFailed failed) async {
    _show(_Failed(failed, retrying: true));
    if (!await widget.startup.release()) {
      _show(_RestartNeeded(failed));
      return;
    }
    _show(const _Starting(slow: true));
    await _start();
  }

  Future<void> _copy(StartupFailed failed) async {
    final package = await widget.package();
    await Clipboard.setData(
      ClipboardData(
        text: startupReport(
          failure: ErrorFacts.of(failed.stage.name, failed.error, failed.stack),
          version: package.version,
          androidSdk: failed.androidSdk,
          abi: '${Abi.current()}',
          installer: package.installer,
          recent: widget.log.entries,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (_phase) {
    _Ready(:final result) => widget.app(result),
    // Never on screen: the first frame waits for one of the others.
    _Starting(slow: false) => ColoredBox(
      color: MediaQuery.platformBrightnessOf(context) == Brightness.dark
          ? QuoinColors.dark.bg
          : QuoinColors.light.bg,
    ),
    _Starting(slow: true) => _StartupShell(child: const _LoadingPage()),
    _Failed(:final result, :final retrying) => _StartupShell(
      preferences: result.preferences,
      child: _FailedPage(
        onRetry: retrying ? null : () => _retry(result),
        onCopy: () => _copy(result),
      ),
    ),
    _RestartNeeded(:final result) => _StartupShell(
      preferences: result.preferences,
      child: _FailedPage(onCopy: () => _copy(result), restart: true),
    ),
  };
}

class _StartupShell extends StatelessWidget {
  const _StartupShell({this.preferences, required this.child});

  final SharedPreferencesWithCache? preferences;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    String? theme;
    String? language;
    if (preferences case final prefs?) {
      try {
        final stored = SettingsLocalDataSource(prefs).read();
        (theme, language) = (stored.theme, stored.language);
      } on Exception {
        // The system's theme and language, then.
      }
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: quoinLightTheme,
      darkTheme: quoinDarkTheme,
      themeMode: ThemeMode.values.asNameMap()[theme] ?? ThemeMode.system,
      locale: language == null ? null : Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: resolveQuoinLocale,
      builder: (context, page) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: quoinOverlayStyle(Theme.of(context).brightness),
        child: page!,
      ),
      home: child,
    );
  }
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final c = QuoinColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(QuoinSpace.gutter),
            child: Semantics(
              liveRegion: true,
              child: Column(
                spacing: QuoinSpace.gutter,
                children: [
                  const QuoinMark(),
                  Column(
                    spacing: QuoinSpace.s,
                    children: [
                      Text(
                        l10n.startupLoadingTitle,
                        textAlign: TextAlign.center,
                        style: type.title.copyWith(fontWeight: FontWeight.w400),
                      ),
                      Text(
                        l10n.startupLoadingBody,
                        textAlign: TextAlign.center,
                        style: type.secondary.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FailedPage extends StatelessWidget {
  const _FailedPage({this.onRetry, required this.onCopy, this.restart = false});

  final VoidCallback? onRetry;
  final Future<void> Function() onCopy;
  final bool restart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Future<void> copy() async {
      await onCopy();
      if (!context.mounted) return;
      showQuoinToast(
        context,
        tone: QuoinToastTone.neutral,
        title: l10n.startupDetailsCopied,
        body: l10n.startupDetailsCopiedBody,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: QuoinIcons.alert,
          negative: true,
          title: restart ? l10n.startupRestartTitle : l10n.startupFailedTitle,
          body: restart ? l10n.startupRestartBody : l10n.startupFailedBody,
          actionLabel: restart ? null : l10n.startupRetry,
          onAction: restart ? null : onRetry ?? () {},
          secondaryLabel: l10n.startupCopyDetails,
          secondaryIcon: QuoinIcons.copy,
          onSecondary: copy,
        ),
      ),
    );
  }
}
