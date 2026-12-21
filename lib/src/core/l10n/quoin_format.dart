import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';

// Written by code point: one is invisible, the other looks like a hyphen.
final _nbsp = String.fromCharCode(0x00A0);
final _minus = String.fromCharCode(0x2212);

/// Amounts and percentages as the web's `createFormat` writes them (Intl in
/// es-ES and en-GB), built from the decimal itself: no `double` on the way.
///
/// es-ES groups thousands only from five integer digits (CLDR's minimum
/// grouping digits is 2): «1234,56 €» but «12.345,67 €». Rounding is half up,
/// away from zero, as Intl's. A negative that rounds to zero keeps its sign,
/// as Intl does («−0,0 %»), except in a signed figure. Signed figures and
/// percentages use the minus sign (U+2212), as wide as the plus.
///
/// With [hidden], what tells the portfolio's size (amounts, quantities) is
/// [hiddenMark]; prices and percentages stay, as they are public or relative.
class QuoinFormat {
  const QuoinFormat(this.languageCode, {this.hidden = false});

  factory QuoinFormat.of(BuildContext context) => QuoinFormat(
    Localizations.localeOf(context).languageCode,
    hidden: AmountsHidden.of(context),
  );

  /// The same length whatever the amount, so it does not tell its digits.
  static const hiddenMark = '•••';

  final String languageCode;
  final bool hidden;

  /// Never hides: for figures that are not the user's, such as a legal limit
  /// or a file's size.
  QuoinFormat get plain => hidden ? QuoinFormat(languageCode) : this;

  bool get _es => languageCode == 'es';
  String get _group => _es ? '.' : ',';
  String get _decimal => _es ? ',' : '.';

  String date(DateTime instant, String zone) =>
      day(calendarDateOf(instant, zone));

  String day(CalendarDate date) =>
      DateFormat.yMMMd(languageCode)
          .format(DateTime(date.year, date.month, date.day));

  String dayMonth(DateTime instant, String zone) {
    final d = calendarDateOf(instant, zone);
    return DateFormat.MMMd(languageCode)
        .format(DateTime(d.year, d.month, d.day));
  }

  String month(CalendarDate date) {
    final text = DateFormat(
      'LLLL y',
      languageCode,
    ).format(DateTime(date.year, date.month));
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  String money(Money value, {bool floorNonZero = false, int decimals = 2}) {
    if (hidden) return hiddenMark;
    final amount = value.amount;
    if (floorNonZero && amount.isPositive && amount.roundTo(2).isZero) {
      return '< ${money(Money.parse('0.01'))}';
    }
    final number = _number(
      amount.abs(),
      minDecimals: decimals,
      maxDecimals: decimals,
    );
    final sign = amount.isNegative ? '-' : '';
    return _es ? '$sign$number$_nbsp€' : '$sign€$number';
  }

  /// A market price: never hidden, as it is public.
  String price(Money value) {
    final amount = value.amount;
    if (amount.isZero || amount.abs() >= Dec.one) return plain.money(value);
    final rounded = amount.roundTo(_leadingZeros(amount) + 4);
    if (rounded.abs() >= Dec.one) return plain.money(Money.of(rounded));
    final zeros = _leadingZeros(rounded);
    final number = _number(
      rounded.abs(),
      minDecimals: zeros + 2,
      maxDecimals: zeros + 4,
    );
    final sign = rounded.isNegative ? '-' : '';
    return _es ? '$sign$number$_nbsp€' : '$sign€$number';
  }

  static int _leadingZeros(Dec fraction) {
    final text = fraction.abs().toString();
    final decimals = text.substring(text.indexOf('.') + 1);
    return decimals.length - decimals.replaceFirst(RegExp('^0+'), '').length;
  }

  ({String text, int sign}) signedMoney(Money value) => hidden
      // The sign stays for its colour: the percentage beside it tells it too.
      ? (text: hiddenMark, sign: value.amount.sign)
      : _signed(value, money(value.isNegative ? value.negate() : value));

  ({String text, int sign}) signedPrice(Money value) =>
      _signed(value, price(value.isNegative ? value.negate() : value));

  ({String text, int sign}) _signed(Money value, String magnitude) {
    final sign = value.amount.sign;
    final prefix = switch (sign) {
      > 0 => '+',
      < 0 => _minus,
      _ => '',
    };
    return (text: '$prefix$magnitude', sign: sign);
  }

  ({String text, int sign}) gainLine(Money amount, Dec? fraction) {
    final money = signedMoney(amount);
    return (
      text: fraction == null
          ? money.text
          // Beside the dots, a «·» reads as one more of them.
          : '${money.text}${hidden ? ' ' : ' · '}'
                '${percent(fraction, signed: true)}',
      sign: money.sign,
    );
  }

  String percent(
    Dec fraction, {
    int decimals = 1,
    bool signed = false,
    bool floorNonZero = false,
  }) {
    final value = fraction * Dec.fromInt(100);
    final roundsToZero = value.roundTo(decimals).isZero;
    if (floorNonZero && value.isPositive && roundsToZero) {
      final smallest = Dec.parse('1e-${decimals + 2}');
      return '<${percent(smallest, decimals: decimals)}';
    }
    final number = _number(
      value.abs(),
      minDecimals: decimals,
      maxDecimals: decimals,
    );
    final sign = signed
        ? (roundsToZero ? '' : (value.isNegative ? _minus : '+'))
        : (value.isNegative ? _minus : '');
    return _es ? '$sign$number$_nbsp%' : '$sign$number%';
  }

  /// A tax bracket's rate: one decimal at most, none when it is whole.
  String rate(Dec fraction) {
    final value = fraction * Dec.fromInt(100);
    final whole = value.roundTo(1).compareTo(value.roundTo(0)) == 0;
    return percent(fraction, decimals: whole ? 0 : 1);
  }

  /// Hidden too: a quantity times its public price is the amount.
  String quantity(Dec value, {int minDecimals = 0, int maxDecimals = 10}) {
    if (hidden) return hiddenMark;
    final number = _number(
      value.abs(),
      minDecimals: minDecimals,
      maxDecimals: maxDecimals,
    );
    return value.isNegative ? '-$number' : number;
  }

  String _number(
    Dec magnitude, {
    required int minDecimals,
    required int maxDecimals,
  }) {
    final text = magnitude.roundTo(maxDecimals).toString();
    final point = text.indexOf('.');
    final integer = point < 0 ? text : text.substring(0, point);
    final decimals = (point < 0 ? '' : text.substring(point + 1)).padRight(
      minDecimals,
      '0',
    );
    final grouped = integer.length < 4
        ? integer
        : integer.replaceAllMapped(
            RegExp(r'\d(?=(\d{3})+$)'),
            (m) => '${m[0]}$_group',
          );
    return decimals.isEmpty ? grouped : '$grouped$_decimal$decimals';
  }
}

/// Whether [QuoinFormat.of] hides amounts below it.
class AmountsHidden extends InheritedWidget {
  const AmountsHidden({super.key, required this.hidden, required super.child});

  final bool hidden;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmountsHidden>()?.hidden ??
      false;

  @override
  bool updateShouldNotify(AmountsHidden old) => hidden != old.hidden;
}

/// [text] for the screen reader: a hidden figure is read as «Importe oculto»,
/// never as its dots.
String spoken(BuildContext context, String text) =>
    text.contains(QuoinFormat.hiddenMark)
    ? text.replaceAll(
        QuoinFormat.hiddenMark,
        AppLocalizations.of(context).amountHidden,
      )
    : text;
