import 'package:flutter/material.dart';

import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/ui/molecules/icon_tile.dart';

class LockScreen extends StatelessWidget {
  const LockScreen({super.key, required this.state, required this.onUnlock});

  final AppLockState state;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = QuoinColors.of(context);
    final type = QuoinType.of(context);
    final state = this.state;
    final problem = switch (state) {
      Locked(failure: AuthLockedOutFailure()) => l10n.lockLockedOut,
      Locked(failure: _?) => l10n.lockUnavailable,
      _ => null,
    };
    return Material(
      color: c.bg,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(QuoinSpace.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: QuoinSpace.card,
              children: [
                const IconTile(icon: QuoinIcons.privacy),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.lockTitle,
                    textAlign: TextAlign.center,
                    style: type.title,
                  ),
                ),
                if (problem != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      problem,
                      textAlign: TextAlign.center,
                      style: type.secondary.copyWith(color: c.muted),
                    ),
                  ),
                if (state is Locked)
                  FilledButton(
                    onPressed: state.asking ? null : onUnlock,
                    child: Text(l10n.lockUnlock),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
