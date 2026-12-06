import 'dart:math' as math;

import '../decimal/dec.dart';

typedef CashFlow = ({int t, double amount});

const int yearMs = 365 * 24 * 60 * 60 * 1000;

const _rateFloor = -0.999999;
const _rateCeiling = 1e6;
const _newtonSteps = 50;
const _bisectionSteps = 200;
const _npvTolerance = 1e-9;
const _rateTolerance = 1e-10;

typedef _Discounted = ({
  List<double> years,
  List<double> amounts,
  double scale
});

_Discounted _prepare(List<CashFlow> flows) {
  final t0 = flows.map((f) => f.t).reduce(math.min);
  return (
    years: [for (final f in flows) (f.t - t0) / yearMs],
    amounts: [for (final f in flows) f.amount],
    scale: flows.map((f) => f.amount.abs()).reduce(math.max),
  );
}

double _npv(_Discounted d, double rate) {
  var sum = 0.0;
  for (var i = 0; i < d.amounts.length; i += 1) {
    sum += d.amounts[i] / math.pow(1 + rate, d.years[i]);
  }
  return sum;
}

double _dNpv(_Discounted d, double rate) {
  var sum = 0.0;
  for (var i = 0; i < d.amounts.length; i += 1) {
    final y = d.years[i];
    if (y == 0) continue;
    sum -= (y * d.amounts[i]) / math.pow(1 + rate, y + 1);
  }
  return sum;
}

double? _newtonRate(List<CashFlow> flows, double guess) {
  final d = _prepare(flows);
  final tolerance = d.scale * _npvTolerance;
  var rate = guess;
  for (var i = 0; i < _newtonSteps; i += 1) {
    final f = _npv(d, rate);
    if (!f.isFinite) return null;
    if (f.abs() <= tolerance) return rate;
    final slope = _dNpv(d, rate);
    if (!slope.isFinite || slope == 0) return null;
    final next = rate - f / slope;
    if (!next.isFinite || next <= _rateFloor || next > _rateCeiling) {
      return null;
    }
    if ((next - rate).abs() < _rateTolerance) {
      return _npv(d, next).abs() <= tolerance ? next : null;
    }
    rate = next;
  }
  return null;
}

double? _bisectRate(_Discounted d) {
  var lo = _rateFloor;
  var fLo = _npv(d, lo);
  if (!fLo.isFinite) return null;
  if (fLo == 0) return lo;

  var hi = 0.1;
  var fHi = _npv(d, hi);
  while (fHi.isFinite && fLo * fHi > 0 && hi < _rateCeiling) {
    hi *= 2;
    fHi = _npv(d, hi);
  }
  if (!fHi.isFinite) return null;
  if (fHi == 0) return hi;
  if (fLo * fHi > 0) return null;

  final tolerance = d.scale * _npvTolerance;
  for (var i = 0; i < _bisectionSteps; i += 1) {
    final mid = (lo + hi) / 2;
    final fMid = _npv(d, mid);
    if (!fMid.isFinite) return null;
    if (fMid.abs() <= tolerance || hi - lo < _rateTolerance) return mid;
    if (fLo * fMid < 0) {
      hi = mid;
    } else {
      lo = mid;
      fLo = fMid;
    }
  }
  return (lo + hi) / 2;
}

/// The annual rate that brings [flows] to a net present value of zero, or
/// null when there is none to find.
double? xirr(List<CashFlow> flows, {double guess = 0.1}) {
  if (flows.length < 2) return null;
  if (!flows.every((f) => f.amount.isFinite)) return null;
  if (!flows.any((f) => f.amount > 0)) return null;
  if (!flows.any((f) => f.amount < 0)) return null;
  return _newtonRate(flows, guess) ?? _bisectRate(_prepare(flows));
}

/// A double rate as the six-place ratio the web stores, read from its
/// shortest text as decimal.js reads a JS number.
Dec? fixedRate(double? rate) =>
    rate == null ? null : Dec.parse(Dec.parse(_jsText(rate)).toFixed(6));

String _jsText(double value) {
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
