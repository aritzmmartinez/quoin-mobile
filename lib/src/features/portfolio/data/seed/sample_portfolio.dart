import 'dart:math';

import 'package:drift/drift.dart';
import 'package:quoin_core/quoin_core.dart' hide Instrument, PriceSnapshot;

import 'package:quoin/src/features/portfolio/data/database/prices_database.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/portfolio/domain/entities/sample_instrument.dart';

/// The invented portfolio the app offers to try, dated around [now] so its prices
/// are always recent. Every name and figure is made up; it exists to exercise
/// the screens: categories, a position in dollars, a crypto swap, a closed
/// position, one with no price and one with no category; for Realizado, a
/// loss a year earlier that carries forward, a loss repurchased within two
/// months and rewards received in kind; every instrument icon, a crypto ETP
/// among them. It stores no exchange rates (only the ECB's are ever stored),
/// so its dollar position is shown without a value until the series is
/// fetched, right after it loads.
class SamplePortfolio {
  SamplePortfolio(DateTime now, this._names)
    : _now = now.toUtc(),
      _today = calendarDateOf(now, _zone);

  final DateTime _now;
  final CalendarDate _today;
  final SampleNames _names;
  var _seq = 0;

  late final instruments = [
    _instrument(_fund, 'ETF', 'EQUITY_FUND'),
    _instrument(_bonds, 'ETF', 'BOND_FUND'),
    _instrument(_gold, 'COMMODITY', 'COMMODITY'),
    _instrument(_tech, 'STOCK', 'COMPANY'),
    _instrument(_coin, 'CRYPTO', 'CRYPTO'),
    _instrument(_token, 'CRYPTO', 'CRYPTO'),
    _instrument(_emerging, 'ETF', 'EQUITY_FUND'),
    _instrument(_property, 'ETF', null),
    _instrument(_health, 'ETF', 'EQUITY_FUND'),
    _instrument(_industrial, 'STOCK', 'COMPANY'),
    _instrument(_cryptoEtp, 'ETF', 'CRYPTO'),
  ];

  late final entries = [
    _trade('BUY', _fund, 420, '40', '3600', fees: '1'),
    _trade('BUY', _fund, 300, '20', '1900', fees: '1'),
    _trade('BUY', _fund, 120, '15', '1530', fees: '1'),
    _trade('BUY', _bonds, 400, '30', '1500', fees: '1'),
    _trade('SELL', _bonds, 90, '5', '248', fees: '1'),
    _trade('BUY', _gold, 260, '25', '1050', fees: '1'),
    _trade('BUY', _tech, 200, '12', '2170', fees: '1.09', usd: '1.0850'),
    _trade('BUY', _coin, 380, '0.9', '2700'),
    ..._reward(_coin, 150, '0.1', '410'),
    _trade('SELL', _coin, 60, '0.4', '1600', swap: '$sampleMarker-swap'),
    _trade(
      'BUY',
      _token,
      60,
      '500',
      '1580',
      fees: '30',
      swap: '$sampleMarker-swap',
    ),
    _trade('BUY', _emerging, 180, '18', '720', fees: '1'),
    _trade('BUY', _property, 240, '40', '1000', fees: '1'),
    _trade('BUY', _health, 360, '10', '800', fees: '1'),
    _trade('SELL', _health, 30, '10', '910', fees: '1'),
    _trade('BUY', _industrial, 500, '20', '600', fees: '1'),
    _trade('SELL', _industrial, 400, '20', '480', fees: '1'),
    _trade('SELL', _emerging, _lossSale, '8', '280', fees: '1'),
    _trade('BUY', _emerging, _rebuy, '5', '190', fees: '1'),
    ..._reward(_coin, 40, '0.0057', '25'),
    _trade('BUY', _cryptoEtp, 210, '30', '660', fees: '1'),
  ];

  late final prices = [
    _price(_fund, '108.42'),
    _price(_bonds, '50.15'),
    _price(_gold, '48.90'),
    _price(_tech, '214.30', currency: 'USD'),
    _price(_coin, '4380'),
    _price(_token, '3.42'),
    _price(_property, '23.70'),
    _price(_cryptoEtp, '24.80'),
  ];

  // Fiscal opens on the current year, so the repurchased loss falls in it
  // whatever day the sample loads: early in the year the buy goes before the
  // sale, still inside its two months.
  int get _lossSale => min(100, _dayOfYear);
  int get _rebuy => _lossSale >= 30 ? _lossSale - 30 : _lossSale + 30;
  int get _dayOfYear => DateTime.utc(
    _today.year,
    _today.month,
    _today.day,
  ).difference(DateTime.utc(_today.year)).inDays;

  static const _zone = 'Europe/Madrid';
  static const _fund = SampleInstrument.fund;
  static const _bonds = SampleInstrument.bonds;
  static const _gold = SampleInstrument.gold;
  static const _tech = SampleInstrument.tech;
  static const _coin = SampleInstrument.coin;
  static const _cryptoEtp = SampleInstrument.cryptoEtp;
  static const _token = SampleInstrument.token;
  static const _emerging = SampleInstrument.emerging;
  static const _property = SampleInstrument.property;
  static const _health = SampleInstrument.health;
  static const _industrial = SampleInstrument.industrial;

  InstrumentCompanion _instrument(
    SampleInstrument instrument,
    String type,
    String? exposureKind,
  ) => InstrumentCompanion.insert(
    id: instrument.id,
    name: _names(instrument),
    type: type,
    exposureKind: Value(exposureKind),
    createdAt: _now,
  );

  LedgerEntryCompanion _trade(
    String type,
    SampleInstrument instrument,
    int daysAgo,
    String quantity,
    String grossAmount, {
    String fees = '0',
    String? usd,
    String? swap,
    String funding = 'CASH',
  }) {
    final id = '$sampleMarker-${++_seq}';
    final day = DateTime.utc(
      _today.year,
      _today.month,
      _today.day - daysAgo,
      9,
    );
    // A sale dated today may not be in the future.
    final ts = day.isAfter(_now) ? _now : day;
    final price = Dec.parse(grossAmount).dividedBy(Dec.parse(quantity));
    return LedgerEntryCompanion.insert(
      id: id,
      ts: ts,
      type: type,
      instrumentId: Value(instrument.id),
      quantity: Value(quantity),
      price: Value('$price'),
      grossAmount: grossAmount,
      fees: Value(fees),
      currency: usd == null ? baseCurrency : 'USD',
      fxSource: Value(usd == null ? 'IDENTITY' : 'ECB'),
      fxDate: Value(usd == null ? null : rateDayFor(dayOf(ts, _zone))),
      fxRate: Value(usd),
      fxDirection: Value(usd == null ? null : 'QUOTE_PER_BASE'),
      linkId: Value(swap),
      linkKind: Value(swap == null ? null : 'swap'),
      funding: Value(funding),
      account: const Value('sample'),
      source: const Value('SAMPLE'),
      externalId: Value(id),
      createdAt: _now,
    );
  }

  /// Units received as income, as Quoin books a Kraken reward: the units
  /// arrive in kind (a BUY) and the same value is income (a DIVIDEND), at the
  /// same instant, so their cash adds up to nothing.
  List<LedgerEntryCompanion> _reward(
    SampleInstrument instrument,
    int daysAgo,
    String quantity,
    String gross,
  ) {
    final units = _trade(
      'BUY',
      instrument,
      daysAgo,
      quantity,
      gross,
      funding: 'IN_KIND',
    );
    return [
      units,
      LedgerEntryCompanion.insert(
        id: '${units.id.value}:income',
        ts: units.ts.value,
        type: 'DIVIDEND',
        instrumentId: Value(instrument.id),
        grossAmount: gross,
        currency: baseCurrency,
        fxSource: const Value('IDENTITY'),
        funding: const Value('IN_KIND'),
        account: const Value('sample'),
        source: const Value('SAMPLE'),
        externalId: Value('${units.id.value}:income'),
        createdAt: _now,
      ),
    ];
  }

  PriceSnapshotCompanion _price(
    SampleInstrument instrument,
    String price, {
    String currency = baseCurrency,
  }) => PriceSnapshotCompanion.insert(
    id: '$sampleMarker-price-${instrument.id}',
    instrumentId: instrument.id,
    price: price,
    currency: currency,
    asOf: DateTime.utc(_today.year, _today.month, _today.day - 1, 16, 30),
    source: const Value('SAMPLE'),
    createdAt: _now,
  );
}
