import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';
import 'package:quoin/src/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:quoin/src/features/sync/domain/usecases/run_effects.dart';

class LoadSamplePortfolio {
  const LoadSamplePortfolio(this._repository, this._ensureRates);

  final PortfolioRepository _repository;
  final EnsureRatesFrom _ensureRates;

  Future<Result<void>> call(DateTime now, SampleNames names) =>
      _repository.loadSample(now, names);

  /// Brings the ECB rates that value the sample's position in dollars.
  Future<void> rates() async {
    final ledger = await _repository.load();
    if (ledger case Ok(:final value)) {
      final zone = jurisdictionOf(value.residence).zone;
      final needs = <String, String>{};
      for (final event in value.events) {
        if (event.currency == baseCurrency) continue;
        final day = dayOf(event.ts, zone);
        final known = needs[event.currency];
        if (known == null || day.compareTo(known) < 0) {
          needs[event.currency] = day;
        }
      }
      if (needs.isNotEmpty) await _ensureRates(needs, zone: zone);
    }
  }
}
