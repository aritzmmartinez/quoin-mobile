import '../calendar/calendar_date.dart';
import '../calendar/day.dart';
import '../decimal/dec.dart';
import '../domain/residence.dart';
import '../money/money.dart';
import 'citation.dart';
import 'territory.dart';

enum RepurchaseAssetClass {
  listedSecurity('listed-security'),
  fungibleCrypto('fungible-crypto'),
  unclassified('unclassified');

  const RepurchaseAssetClass(this.code);

  final String code;
}

/// The class an instrument's type puts it in for the repurchase rule. A bond
/// held directly yields income from movable capital, outside the repurchase
/// rule, and a commodity held directly would fall under a rule that is not
/// modelled, so none covers them.
RepurchaseAssetClass repurchaseAssetClassOf(String instrumentType) =>
    switch (instrumentType) {
      'ETF' || 'STOCK' => RepurchaseAssetClass.listedSecurity,
      'CRYPTO' => RepurchaseAssetClass.fungibleCrypto,
      'BOND' || 'COMMODITY' || 'CASH' => RepurchaseAssetClass.unclassified,
      _ => throw ArgumentError.value(
          instrumentType,
          'instrumentType',
          'No repurchase asset class',
        ),
    };

/// Which purchases in the window count: [all] reads "hubiera adquirido"
/// literally, so units received in kind (a reward, a saveback) are an
/// acquisition; [cashOnly] leaves them out of the window and out of the
/// recipients of the deferral. Homogeneity is always the instrument id.
enum RepurchaseAcquisitions { all, cashOnly }

/// Pérdidas no computables por recompra: one entry per asset class and
/// period over one engine, cited by its [source]. A territory's rules live in
/// [territoryRules].
///
/// [from] and [to] are calendar days of the transmission in the residence's
/// zone, inclusive.
final class RepurchaseRule {
  const RepurchaseRule({
    required this.assetClass,
    required this.windowMonths,
    required this.acquisitions,
    required this.from,
    required this.to,
    required this.source,
  });

  final RepurchaseAssetClass assetClass;
  final int windowMonths;
  final RepurchaseAcquisitions acquisitions;
  final String? from;
  final String? to;
  final Citation source;
}

RepurchaseRule? repurchaseRuleFor(
  Territory territory,
  RepurchaseAssetClass assetClass,
  CalendarDate saleDay, [
  List<RepurchaseRule>? rules,
]) {
  final day = saleDay.toString();
  for (final rule in rules ?? territoryRules(territory).repurchase) {
    if (rule.assetClass == assetClass &&
        (rule.from == null || rule.from!.compareTo(day) <= 0) &&
        (rule.to == null || day.compareTo(rule.to!) <= 0)) {
      return rule;
    }
  }
  return null;
}

/// The period a territory values a crypto swap at the greater of its two
/// sides, and the norm that says so. [from] and [to] are calendar days of the
/// swap in the residence's zone, inclusive; null is open.
final class SwapValuationRule {
  const SwapValuationRule({this.from, this.to, required this.source});

  final String? from;
  final String? to;
  final Citation source;
}

SwapValuationRule? swapValuationRuleFor(
  Territory territory,
  String swapDay, [
  List<SwapValuationRule>? rules,
]) {
  for (final rule in rules ?? territoryRules(territory).swapValuation) {
    if ((rule.from == null || rule.from!.compareTo(swapDay) <= 0) &&
        (rule.to == null || swapDay.compareTo(rule.to!) <= 0)) {
      return rule;
    }
  }
  return null;
}

/// Coeficientes de actualización (art. 45.2 of the Basque IRPF norms): one
/// table per year of transmission, keyed by year of acquisition. The earliest
/// year listed covers every year before it.
final class AcquisitionCoefficientTable {
  const AcquisitionCoefficientTable({
    required this.saleYear,
    required this.source,
    required this.coefficients,
  });

  final int saleYear;
  final Citation source;
  final Map<int, String> coefficients;
}

/// How a sale's acquisition cost was updated. Null where the territory has no
/// coefficients; [source] null where it has them but none for [saleYear], so
/// the cost stays historical. A table never reaches another year.
final class CostUpdate {
  const CostUpdate({required this.saleYear, required this.source});

  final int saleYear;
  final Citation? source;
}

/// Every decree of coefficients so far: bought on 31 December 1994 takes
/// 1995's.
const _lastDayOf1994 = '1994-12-31';

CostUpdate? costUpdateFor(Territory territory, int saleYear) {
  final tables = territoryRules(territory).acquisitionCoefficients;
  if (tables.isEmpty) return null;
  final table = tables.where((t) => t.saleYear == saleYear).firstOrNull;
  return CostUpdate(saleYear: saleYear, source: table?.source);
}

/// The coefficient a lot acquired at [acquiredAt] takes in a sale at
/// [saleTs], or null when none applies.
String? acquisitionCoefficient(
  Jurisdiction jurisdiction,
  DateTime saleTs,
  DateTime acquiredAt,
) {
  final saleYear = fiscalYearOf(saleTs, jurisdiction.zone);
  final table = territoryRules(jurisdiction.territory)
      .acquisitionCoefficients
      .where((t) => t.saleYear == saleYear)
      .firstOrNull;
  if (table == null) return null;

  final earliest = table.coefficients.keys.reduce((a, b) => a < b ? a : b);
  final acquiredYear = fiscalYearOf(acquiredAt, jurisdiction.zone);
  final year = dayOf(acquiredAt, jurisdiction.zone) == _lastDayOf1994
      ? 1995
      : (acquiredYear < earliest ? earliest : acquiredYear);
  final coefficient = table.coefficients[year];
  if (coefficient == null) {
    throw RangeError(
      'No coefficient for an acquisition in $year in the $saleYear table of '
      '${jurisdiction.territory.name}',
    );
  }
  return coefficient;
}

final class TaxBracket {
  const TaxBracket(this.from, this.to, this.rate);

  final String from;
  final String? to;
  final String rate;
}

final class SavingsBaseTaxScale {
  const SavingsBaseTaxScale({
    required this.year,
    required this.source,
    required this.brackets,
  });

  final int year;

  final Citation source;
  final List<TaxBracket> brackets;
}

/// The latest scale on file whose year is not after [year]; none for a year
/// before the first, because a scale never reaches back past its own year.
SavingsBaseTaxScale? getTaxScale(Territory territory, int year) {
  SavingsBaseTaxScale? inForce;
  for (final scale in territoryRules(territory).savingsScales) {
    if (scale.year <= year && (inForce == null || scale.year > inForce.year)) {
      inForce = scale;
    }
  }
  return inForce;
}

Money computeSavingsQuota(Money netBase, SavingsBaseTaxScale scale) {
  if (!netBase.isPositive) return Money.zero;
  final base = netBase.amount;
  var quota = Money.zero;
  for (final bracket in scale.brackets) {
    final from = Dec.parse(bracket.from);
    if (base <= from) break;
    final to = bracket.to == null ? base : minDec(Dec.parse(bracket.to!), base);
    final taxable = to - from;
    if (taxable <= Dec.zero) continue;
    quota = quota.add(Money.of(taxable).scaleBy(Dec.parse(bracket.rate)));
  }
  return quota;
}

Dec minDec(Dec a, Dec b) => a <= b ? a : b;

Dec maxDec(Dec a, Dec b) => a >= b ? a : b;

Dec sumDec(Iterable<Dec> values) => values.fold(Dec.zero, (a, b) => a + b);
