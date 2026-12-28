import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_names.dart';
import 'package:quoin/src/ui/organisms/quoin_toast.dart';

Future<bool> holdsSample(WidgetRef ref) async =>
    switch (await ref.read(ledgerProvider.future)) {
      Ok(:final value) => value.holdsSample,
      Err() => false,
    };

Future<void> loadSample(BuildContext context, WidgetRef ref) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final load = ref.read(loadSamplePortfolioProvider);
  final result = await load(
    ref.read(nowProvider)(),
    sampleNames(AppLocalizations.of(context)),
  );
  container.invalidate(ledgerProvider);
  if (result is Err) {
    if (!context.mounted) return;
    return showQuoinToast(
      context,
      tone: QuoinToastTone.negative,
      title: AppLocalizations.of(context).sampleLoadFailed,
    );
  }
  await load.rates();
  container.invalidate(ledgerProvider);
}

/// Whether the sample is gone.
Future<bool> clearSample(BuildContext context, WidgetRef ref) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final result = await ref.read(clearSamplePortfolioProvider)();
  container.invalidate(ledgerProvider);
  final cleared = result is Ok;
  if (context.mounted) {
    final l10n = AppLocalizations.of(context);
    showQuoinToast(
      context,
      tone: cleared ? QuoinToastTone.positive : QuoinToastTone.negative,
      title: cleared ? l10n.sampleCleared : l10n.sampleClearFailed,
    );
  }
  return cleared;
}
