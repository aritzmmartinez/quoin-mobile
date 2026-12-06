import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/features/settings/presentation/widgets/lock_screen.dart';
import 'package:quoin/src/features/settings/presentation/widgets/privacy_section.dart';

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(lockProvider.notifier);
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        lock.leave();
        if (ref.read(lockProvider) is! Unlocked) {
          SchedulerBinding.instance.scheduleForcedFrame();
        }
      case AppLifecycleState.resumed:
        if (lock.back()) _unlock();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _unlock() {
    if (!mounted) return;
    unawaited(
      ref
          .read(lockProvider.notifier)
          .unlock(unlockPrompt(AppLocalizations.of(context))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lockProvider);
    final open = state is Unlocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: !open,
          child: TickerMode(
            enabled: open,
            child: ExcludeFocus(excluding: !open, child: widget.child),
          ),
        ),
        if (state is Veiled)
          ColoredBox(color: QuoinColors.of(context).bg)
        else if (!open)
          LockScreen(state: state, onUnlock: _unlock),
      ],
    );
  }
}
