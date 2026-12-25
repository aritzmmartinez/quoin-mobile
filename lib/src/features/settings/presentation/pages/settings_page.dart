import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/residence_name.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/ui/atoms/quoin_mark.dart';
import 'package:quoin/src/ui/molecules/quoin_segmented.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_actions.dart';
import 'package:quoin/src/features/settings/presentation/providers/settings_providers.dart';
import 'package:quoin/src/features/settings/presentation/widgets/kraken_prices_sheet.dart';
import 'package:quoin/src/features/settings/presentation/widgets/privacy_section.dart';
import 'package:quoin/src/features/settings/presentation/widgets/residence_sheet.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_settings_section.dart';
import 'package:quoin/src/ui/molecules/settings_row.dart';
import 'package:quoin/src/ui/organisms/quoin_sheet.dart';
import 'package:quoin/src/ui/organisms/settings_section.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';
import 'package:quoin/src/ui/organisms/quoin_toast.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final version = ref.watch(appVersionProvider).value;
    final kraken = ref.watch(krakenPricesProvider);
    final residence = switch (ref.watch(residenceProvider).value) {
      Ok(:final value) => value,
      Err() || null => null,
    };

    final themes = {
      ThemeMode.system: l10n.optionSystem,
      ThemeMode.light: l10n.themeLight,
      ThemeMode.dark: l10n.themeDark,
    };
    final languages = <Locale?, String>{
      null: l10n.optionSystem,
      const Locale('es'): l10n.languageSpanish,
      const Locale('en'): l10n.languageEnglish,
    };

    return QuoinPage.list(
      title: l10n.tabSettings,
      children: [
        _AppHeader(version: version),
        const SizedBox(height: QuoinSpace.section),
        const SyncSettingsSection(),
        const SizedBox(height: QuoinSpace.section),
        SettingsSection(
          title: l10n.settingsPreferences,
          rows: [
            SettingsRow(
              icon: QuoinIcons.theme,
              label: l10n.settingsTheme,
              control: QuoinSegmented<ThemeMode>(
                segments: [
                  for (final MapEntry(:key, :value) in themes.entries)
                    (key, value),
                ],
                selected: themeMode,
                onChanged: (mode) => _save(
                  context,
                  ref.read(themeModeProvider.notifier).set(mode),
                ),
              ),
            ),
            SettingsRow(
              icon: QuoinIcons.language,
              label: l10n.settingsLanguage,
              value: languages[locale],
              onTap: () => _choose(
                context,
                title: l10n.settingsLanguage,
                options: languages,
                current: locale,
                onSelected: (locale) => _save(
                  context,
                  ref.read(localeProvider.notifier).set(locale),
                ),
              ),
            ),
            SettingsRow(
              icon: QuoinIcons.currency,
              label: l10n.settingsCurrency,
              comingSoon: true,
            ),
          ],
        ),
        const SizedBox(height: QuoinSpace.section),
        const PrivacySection(),
        const SizedBox(height: QuoinSpace.section),
        SettingsSection(
          title: l10n.settingsData,
          rows: [
            SettingsRow(
              icon: QuoinIcons.crypto,
              label: l10n.settingsKrakenPrices,
              subtitle: l10n.krakenAttribution,
              toggled: kraken,
              onToggle: (on) => on
                  ? openKrakenPrices(context, ref)
                  : _save(
                      context,
                      ref.read(krakenPricesProvider.notifier).set(false),
                    ),
            ),
            SettingsRow(
              icon: QuoinIcons.residence,
              label: l10n.settingsResidence,
              subtitle: residence == null
                  ? null
                  : residenceName(l10n, residence),
              onTap: residence == null
                  ? null
                  : () => _chooseResidence(context, ref, residence),
            ),
            SettingsRow(
              icon: QuoinIcons.upload,
              label: l10n.importCsv,
              subtitle: l10n.settingsImportBrokers,
              onTap: () => context.push(Routes.import),
            ),
          ],
        ),
        const SizedBox(height: QuoinSpace.section),
        SettingsSection(
          title: l10n.settingsAbout,
          rows: [
            SettingsRow(
              icon: QuoinIcons.thirdPartyLicenses,
              label: l10n.settingsThirdPartyLicenses,
              onTap: () => context.push(Routes.licenses),
            ),
          ],
        ),
        if (kDebugMode) ...[
          const SizedBox(height: QuoinSpace.section),
          SettingsSection(
            title: 'Debug',
            rows: [
              SettingsRow(
                icon: QuoinIcons.gallery,
                label: 'Galería de componentes',
                onTap: () => context.push(Routes.gallery),
              ),
              SettingsRow(
                icon: QuoinIcons.theme,
                label: 'Barra sin shaders',
                subtitle: 'La de Android 12L y anteriores',
                toggled: ref.watch(forcePlainBarProvider),
                onToggle: ref.read(forcePlainBarProvider.notifier).set,
              ),
              SettingsRow(
                icon: QuoinIcons.sampleData,
                label: 'Cargar cartera de ejemplo',
                onTap: () async {
                  await ref.read(clearPortfolioProvider)();
                  if (context.mounted) await loadSample(context, ref);
                },
              ),
              SettingsRow(
                icon: QuoinIcons.upload,
                label: 'Importar lote de ejemplo',
                onTap: () => context.push(Routes.importSample),
              ),
              SettingsRow(
                icon: QuoinIcons.clearData,
                label: 'Vaciar cartera',
                onTap: () => _debugWrite(
                  context,
                  ref,
                  ref.read(clearPortfolioProvider)(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AppHeader extends StatelessWidget {
  const _AppHeader({required this.version});

  final String? version;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    return MergeSemantics(
      child: Row(
        spacing: QuoinSpace.m,
        children: [
          const QuoinMark(extent: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: QuoinSpace.xxs,
              children: [
                Text('Quoin', style: type.subhead),
                Text(
                  version == null
                      ? l10n.licenseName
                      : l10n.settingsAppVersion(version!, l10n.licenseName),
                  style: type.secondary.copyWith(
                    color: QuoinColors.of(context).muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _chooseResidence(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final picked = await showResidenceSheet(context, current);
  if (picked == null) return;
  final result = await ref.read(setResidenceProvider)(picked);
  // The zone and the rules of every ledger screen follow the residence.
  ref.invalidate(ledgerProvider);
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      break;
    case Err():
      final l10n = AppLocalizations.of(context);
      showQuoinToast(
        context,
        tone: QuoinToastTone.negative,
        title: l10n.settingsResidenceFailed,
        body: l10n.settingsResidenceFailedBody,
      );
  }
}

Future<void> _save(BuildContext context, Future<Result<void>> saving) async {
  final result = await saving;
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      break;
    case Err():
      final l10n = AppLocalizations.of(context);
      showQuoinToast(
        context,
        tone: QuoinToastTone.negative,
        title: l10n.settingsSaveFailed,
        body: l10n.settingsSaveFailedBody,
      );
  }
}

/// Debug only, so not localised: invented data is never shown in release.
Future<void> _debugWrite(
  BuildContext context,
  WidgetRef ref,
  Future<Result<void>> writing,
) async {
  final result = await writing;
  ref.invalidate(ledgerProvider);
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      showQuoinToast(context, tone: QuoinToastTone.positive, title: 'Hecho');
    case Err():
      showQuoinToast(
        context,
        tone: QuoinToastTone.negative,
        title: 'No se ha podido escribir en la base',
      );
  }
}

Future<void> _choose<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  required T current,
  required Future<void> Function(T) onSelected,
}) async {
  final picked = await showQuoinChoice(
    context,
    title: title,
    options: [
      for (final MapEntry(:key, :value) in options.entries)
        (value: key, label: value),
    ],
    selected: current,
  );
  if (picked != null) await onSelected(picked.value);
}
