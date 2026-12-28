import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';
import 'package:quoin/src/features/portfolio/domain/repositories/portfolio_repository.dart';

class LocalizeSampleNames {
  const LocalizeSampleNames(this._repository);

  final PortfolioRepository _repository;

  Future<Result<bool>> call(SampleNames names) =>
      _repository.renameSample(names);
}
