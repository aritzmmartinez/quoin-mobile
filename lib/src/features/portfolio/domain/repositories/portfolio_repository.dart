import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/domain/entities/portfolio_ledger.dart';
import 'package:quoin/src/features/portfolio/domain/entities/price_series.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';

abstract interface class PortfolioRepository {
  Future<Result<PortfolioLedger>> load();

  Future<Result<PriceSeries?>> priceSeries(String instrumentId);

  Future<Result<Map<String, List<PriceSnapshot>>>> priceHistories(
    List<String> instrumentIds,
  );

  Future<Result<void>> loadSample(DateTime now, SampleNames names);

  Future<Result<bool>> renameSample(SampleNames names);

  Future<Result<void>> clearSample();

  Future<Result<void>> setExposure(
    String id,
    ExposureKind? kind,
    String? leafId,
  );

  Future<Result<void>> clear();
}
