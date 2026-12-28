import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/domain/entities/instrument_chart.dart';
import 'package:quoin/src/features/portfolio/domain/entities/instrument_detail.dart';
import 'package:quoin/src/features/portfolio/domain/entities/movement.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_chart.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_ledger.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/domain/repositories/kraken_repository.dart';
import 'package:quoin/src/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/clear_portfolio.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/clear_sample_portfolio.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/get_portfolio_overview.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/instrument_chart_of.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/instrument_detail_of.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/load_ledger.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/load_sample_portfolio.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/localize_sample_names.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/movements_of.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/portfolio_chart_of.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/pull_kraken_prices.dart';
import 'package:quoin/src/features/portfolio/domain/usecases/set_instrument_category.dart';
import 'package:quoin/src/features/sync/presentation/providers/sync_providers.dart';

final portfolioRepositoryProvider = Provider<PortfolioRepository>(
  (ref) => throw UnimplementedError('portfolioRepositoryProvider not bound'),
);

final krakenRepositoryProvider = Provider<KrakenRepository>(
  (ref) => throw UnimplementedError('krakenRepositoryProvider not bound'),
);

final krakenHoldProvider = Provider((ref) => KrakenHold());

final pullKrakenPricesProvider = Provider(
  (ref) => PullKrakenPrices(
    ref.watch(krakenRepositoryProvider),
    ref.watch(ensureRatesFromProvider),
    ref.watch(krakenHoldProvider),
    now: ref.watch(nowProvider),
  ),
);

final loadLedgerProvider = Provider(
  (ref) => LoadLedger(ref.watch(portfolioRepositoryProvider)),
);
final loadPriceSeriesProvider = Provider(
  (ref) => LoadPriceSeries(ref.watch(portfolioRepositoryProvider)),
);
final loadPriceHistoriesProvider = Provider(
  (ref) => LoadPriceHistories(ref.watch(portfolioRepositoryProvider)),
);
final backgroundProvider = Provider<Background>((ref) => Isolate.run);
final loadSamplePortfolioProvider = Provider(
  (ref) => LoadSamplePortfolio(
    ref.watch(portfolioRepositoryProvider),
    ref.watch(ensureRatesFromProvider),
  ),
);
final localizeSampleNamesProvider = Provider(
  (ref) => LocalizeSampleNames(ref.watch(portfolioRepositoryProvider)),
);
final clearSamplePortfolioProvider = Provider(
  (ref) => ClearSamplePortfolio(ref.watch(portfolioRepositoryProvider)),
);
final clearPortfolioProvider = Provider(
  (ref) => ClearPortfolio(ref.watch(portfolioRepositoryProvider)),
);

final setInstrumentCategoryProvider = Provider(
  (ref) => SetInstrumentCategory(ref.watch(portfolioRepositoryProvider)),
);

final nowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final ledgerProvider = FutureProvider<Result<PortfolioLedger>>(
  (ref) => ref.watch(loadLedgerProvider)(),
);

final holdsSampleProvider = Provider<bool>(
  (ref) => switch (ref.watch(ledgerProvider).value) {
    Ok(:final value) => value.holdsSample,
    _ => false,
  },
);

Future<Result<T>> fromLedger<T>(
  Ref ref,
  T Function(PortfolioLedger ledger) compute,
) async => switch (await ref.watch(ledgerProvider.future)) {
  Ok(:final value) => Ok(compute(value)),
  Err(:final failure) => Err(failure),
};

final portfolioOverviewProvider = FutureProvider<Result<PortfolioOverview>>(
  (ref) => fromLedger(ref, (l) => overviewOf(l, ref.watch(nowProvider)())),
);

/// The category Cartera shows, or null for all of them. [reveal] asks Cartera
/// to bring the category's chip into view: it was not picked there.
typedef CategoryFilter = ({String? category, bool reveal});

final categoryFilterProvider =
    NotifierProvider<CategoryFilterController, CategoryFilter>(
      CategoryFilterController.new,
    );

class CategoryFilterController extends Notifier<CategoryFilter> {
  @override
  CategoryFilter build() => (category: null, reveal: false);

  /// Picked in Cartera itself.
  void pick(String? category) => state = (category: category, reveal: false);

  /// Set from elsewhere.
  void open(String? category) {
    if (category == null && state.category == null) return;
    state = (category: category, reveal: true);
  }
}

final movementsProvider =
    FutureProvider<Result<({String zone, List<Movement> rows})>>(
      (ref) => fromLedger(
        ref,
        (l) => (zone: jurisdictionOf(l.residence).zone, rows: movementsOf(l)),
      ),
    );

final instrumentDetailProvider =
    FutureProvider.family<Result<InstrumentDetail?>, String>(
      (ref, id) => fromLedger(
        ref,
        (l) => instrumentDetailOf(l, id, ref.watch(nowProvider)()),
      ),
    );

final instrumentChartProvider =
    FutureProvider.family<Result<InstrumentChart?>, String>((ref, id) async {
      final ledger = await ref.watch(ledgerProvider.future);
      final series = await ref.watch(loadPriceSeriesProvider)(id);
      return switch ((ledger, series)) {
        (Err(:final failure), _) || (_, Err(:final failure)) => Err(failure),
        (Ok(value: final l), Ok(value: final s?)) => Ok(
          instrumentChartOf(l, s, ref.watch(nowProvider)()),
        ),
        (Ok(), Ok(value: null)) => const Ok(null),
      };
    });

final portfolioChartProvider = FutureProvider<Result<PortfolioChart?>>((
  ref,
) async {
  final ledger = await ref.watch(ledgerProvider.future);
  final PortfolioLedger l;
  switch (ledger) {
    case Ok(:final value):
      l = value;
    case Err(:final failure):
      return Err(failure);
  }
  final histories = await ref.watch(loadPriceHistoriesProvider)(l);
  switch (histories) {
    case Ok(:final value):
      final now = ref.watch(nowProvider)();
      return Ok(
        await ref.watch(backgroundProvider)(
          () => portfolioChartOf(l, value, now),
        ),
      );
    case Err(:final failure):
      return Err(failure);
  }
});
