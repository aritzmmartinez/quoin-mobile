import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';

SampleNames sampleNames(AppLocalizations l10n) =>
    (instrument) => switch (instrument) {
      SampleInstrument.fund => l10n.sampleNameFund,
      SampleInstrument.bonds => l10n.sampleNameBonds,
      SampleInstrument.gold => l10n.sampleNameGold,
      SampleInstrument.tech => l10n.sampleNameTech,
      SampleInstrument.coin => l10n.sampleNameCoin,
      SampleInstrument.token => l10n.sampleNameToken,
      SampleInstrument.emerging => l10n.sampleNameEmerging,
      SampleInstrument.property => l10n.sampleNameProperty,
      SampleInstrument.health => l10n.sampleNameHealth,
      SampleInstrument.industrial => l10n.sampleNameIndustrial,
      SampleInstrument.cryptoEtp => l10n.sampleNameCryptoEtp,
    };

class SampleNamesInLanguage extends ConsumerStatefulWidget {
  const SampleNamesInLanguage({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SampleNamesInLanguage> createState() =>
      _SampleNamesInLanguageState();
}

class _SampleNamesInLanguageState extends ConsumerState<SampleNamesInLanguage> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(holdsSampleProvider, (_, _) => _localize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _localize();
  }

  Future<void> _localize() async {
    final names = sampleNames(AppLocalizations.of(context));
    if (!ref.read(holdsSampleProvider)) return;
    final result = await ref.read(localizeSampleNamesProvider)(names);
    if (result case Ok(value: true) when mounted) {
      ref.invalidate(ledgerProvider);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
