import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/ui/molecules/settings_row.dart';
import 'package:quoin/src/ui/organisms/quoin_sheet.dart';
import 'package:quoin/src/ui/organisms/settings_section.dart';
import 'package:quoin/src/ui/organisms/quoin_toast.dart';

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

class PrivacySection extends ConsumerStatefulWidget {
  const PrivacySection({super.key});

  @override
  ConsumerState<PrivacySection> createState() => _PrivacySectionState();
}

class _PrivacySectionState extends ConsumerState<PrivacySection> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hidden = ref.watch(amountsHiddenProvider);
    final lock = ref.watch(appLockSettingsProvider);
    return SettingsSection(
      title: l10n.settingsPrivacy,
      rows: [
        SettingsRow(
          icon: QuoinIcons.hidden,
          label: l10n.privacyHideAmounts,
          subtitle: l10n.privacyHideAmountsDetail,
          toggled: hidden,
          onToggle: (on) =>
              _save(ref.read(amountsHiddenProvider.notifier).set(on)),
        ),
        SettingsRow(
          icon: QuoinIcons.privacy,
          label: l10n.privacyLock,
          subtitle: l10n.privacyLockDetail,
          toggled: lock.on,
          onToggle: _busy ? null : _setLock,
        ),
        if (lock.on)
          SettingsRow(
            icon: QuoinIcons.clock,
            label: l10n.privacyLockDelay,
            value: lockDelayLabel(l10n, lock.delay),
            onTap: () => _chooseDelay(lock.delay),
          ),
      ],
    );
  }

  Future<void> _chooseDelay(LockDelay current) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showQuoinChoice(
      context,
      title: l10n.privacyLockDelay,
      options: [
        for (final delay in LockDelay.values)
          (value: delay, label: lockDelayLabel(l10n, delay)),
      ],
      selected: current,
    );
    if (picked == null) return;
    await _save(
      ref.read(appLockSettingsProvider.notifier).setDelay(picked.value),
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
