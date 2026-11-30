import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/ui/atoms/quoin_card.dart';
import 'package:quoin/src/ui/molecules/quoin_segmented.dart';
import 'package:quoin/src/ui/molecules/settings_row.dart';
import 'package:quoin/src/ui/organisms/quoin_sheet.dart';
import 'package:quoin/src/ui/organisms/quoin_toast.dart';

String privacySummary(
  AppLocalizations l10n, {
  required bool hidden,
  required AppLockSettings lock,
}) {
  final parts = [
    if (hidden) l10n.privacyAmountsHidden,
    if (lock.on) l10n.privacyLockSummary(lockDelayLabel(l10n, lock.delay)),
  ];
  return parts.isEmpty ? l10n.privacyOff : parts.join(' · ');
}

String lockDelayLabel(AppLocalizations l10n, LockDelay delay) =>
    switch (delay) {
      LockDelay.immediate => l10n.lockDelayImmediate,
      LockDelay.oneMinute => l10n.lockDelayOneMinute,
      LockDelay.fiveMinutes => l10n.lockDelayFiveMinutes,
    };

UnlockPrompt unlockPrompt(AppLocalizations l10n) => UnlockPrompt(
  title: l10n.lockPromptTitle,
  hint: l10n.lockPromptHint,
  reason: l10n.lockPromptReason,
  cancel: l10n.lockPromptCancel,
);

Future<void> openPrivacy(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showQuoinSheet<void>(
    context,
    title: l10n.settingsPrivacy,
    subtitle: l10n.privacySheetBody,
    body: (sheet) => const _PrivacyBody(),
  );
}

class _PrivacyBody extends ConsumerStatefulWidget {
  const _PrivacyBody();

  @override
  ConsumerState<_PrivacyBody> createState() => _PrivacyBodyState();
}

class _PrivacyBodyState extends ConsumerState<_PrivacyBody> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final hidden = ref.watch(amountsHiddenProvider);
    final lock = ref.watch(appLockSettingsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QuoinSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: QuoinSpace.card,
        children: [
          QuoinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  label: l10n.privacyHideAmounts,
                  subtitle: l10n.privacyHideAmountsDetail,
                  toggled: hidden,
                  onToggle: (on) =>
                      _save(ref.read(amountsHiddenProvider.notifier).set(on)),
                ),
                Divider(height: 1, thickness: 1, color: c.borderSubtle),
                SettingsRow(
                  label: l10n.privacyLock,
                  subtitle: l10n.privacyLockDetail,
                  toggled: lock.on,
                  onToggle: _busy ? null : _setLock,
                ),
              ],
            ),
          ),
          if (lock.on) ...[
            Text(
              l10n.privacyLockDelay,
              style: type.secondary.copyWith(color: c.muted),
            ),
            QuoinSegmented<LockDelay>(
              segments: [
                for (final delay in LockDelay.values)
                  (delay, lockDelayLabel(l10n, delay)),
              ],
              selected: lock.delay,
              onChanged: (delay) => _save(
                ref.read(appLockSettingsProvider.notifier).setDelay(delay),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _setLock(bool on) async {
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(appLockSettingsProvider.notifier);
    setState(() => _busy = true);
    final result = on
        ? await settings.turnOn(unlockPrompt(l10n))
        : await settings.turnOff();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok() || Err(failure: AuthCancelledFailure()):
        break;
      case Err(failure: NoDeviceLockFailure()):
        showQuoinToast(
          context,
          tone: QuoinToastTone.neutral,
          title: l10n.lockNoDeviceTitle,
          body: l10n.lockNoDeviceBody,
        );
      case Err(failure: AuthLockedOutFailure()):
        showQuoinToast(
          context,
          tone: QuoinToastTone.negative,
          title: l10n.lockLockedOut,
        );
      case Err(failure: AuthUnavailableFailure()):
        showQuoinToast(
          context,
          tone: QuoinToastTone.negative,
          title: l10n.lockUnavailable,
        );
      case Err():
        _saveFailed();
    }
  }

  Future<void> _save(Future<Result<void>> saving) async {
    if (await saving is Err<void> && mounted) _saveFailed();
  }

  void _saveFailed() {
    final l10n = AppLocalizations.of(context);
    showQuoinToast(
      context,
      tone: QuoinToastTone.negative,
      title: l10n.settingsSaveFailed,
    );
  }
}
