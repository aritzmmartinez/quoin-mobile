import 'package:flutter/material.dart';

/// The type scale. Every text style comes from here, by role; no widget sets
/// a font size. Sizes are the base the system font size scales.
///
/// Amounts and percentages take any role's `.mono` (Geist Mono, tabular
/// digits), never a style of their own.
@immutable
class QuoinType extends ThemeExtension<QuoinType> {
  const QuoinType({
    required this.display,
    required this.displayTail,
    required this.heading,
    required this.subhead,
    required this.title,
    required this.field,
    required this.row,
    required this.rowStrong,
    required this.control,
    required this.secondary,
    required this.small,
    required this.section,
  });

  static const standard = QuoinType(
    // The big figure (total wealth, an instrument's value): Geist Mono
    // ExtraLight, as the web sets it.
    display: TextStyle(
      fontFamily: 'GeistMono',
      fontFeatures: _tabular,
      fontSize: 56,
      fontWeight: FontWeight.w200,
      height: 1,
      letterSpacing: -1.7,
    ),
    displayTail: TextStyle(
      fontFamily: 'GeistMono',
      fontFeatures: _tabular,
      fontSize: 28,
      fontWeight: FontWeight.w200,
      height: 1,
      letterSpacing: -0.8,
    ),
    heading: TextStyle(
      fontFamily: 'Geist',
      fontSize: 30,
      fontWeight: FontWeight.w400,
      height: 1.15,
      letterSpacing: -0.45,
    ),
    // A section's heading on a page.
    subhead: TextStyle(
      fontFamily: 'Geist',
      fontSize: 17,
      fontWeight: FontWeight.w500,
      height: 1.3,
      letterSpacing: 0,
    ),
    title: TextStyle(
      fontFamily: 'Geist',
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: -0.2,
    ),
    // What the user types, and the unit beside it.
    field: TextStyle(
      fontFamily: 'Geist',
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.4,
      letterSpacing: 0,
    ),
    // A row's or a card's main line: settings, a position, a tool.
    row: TextStyle(
      fontFamily: 'Geist',
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 1.3,
      letterSpacing: 0,
    ),
    // A card's title, a group's heading inside a card.
    rowStrong: TextStyle(
      fontFamily: 'Geist',
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0,
    ),
    // Buttons, chips, segmented controls.
    control: TextStyle(
      fontFamily: 'Geist',
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 0,
    ),
    // Subtitles, tickers, help, errors, field labels, empty states.
    secondary: TextStyle(
      fontFamily: 'Geist',
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.4,
      letterSpacing: 0,
    ),
    // Bottom bar labels, badges.
    small: TextStyle(
      fontFamily: 'Geist',
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 0.2,
    ),
    // Section headers, set in capitals: hence the tracking.
    section: TextStyle(
      fontFamily: 'Geist',
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 1.1,
    ),
  );

  static const _tabular = [FontFeature.tabularFigures()];

  final TextStyle display;
  final TextStyle displayTail;
  final TextStyle heading;
  final TextStyle subhead;
  final TextStyle title;
  final TextStyle field;
  final TextStyle row;
  final TextStyle rowStrong;
  final TextStyle control;
  final TextStyle secondary;
  final TextStyle small;
  final TextStyle section;

  static QuoinType of(BuildContext context) =>
      Theme.of(context).extension<QuoinType>()!;

  static bool largeText(BuildContext context) {
    final size = of(context).row.fontSize!;
    return MediaQuery.textScalerOf(context).scale(size) >= size * 1.5;
  }

  @override
  QuoinType copyWith({
    TextStyle? display,
    TextStyle? displayTail,
    TextStyle? heading,
    TextStyle? subhead,
    TextStyle? title,
    TextStyle? field,
    TextStyle? row,
    TextStyle? rowStrong,
    TextStyle? control,
    TextStyle? secondary,
    TextStyle? small,
    TextStyle? section,
  }) {
    return QuoinType(
      display: display ?? this.display,
      displayTail: displayTail ?? this.displayTail,
      heading: heading ?? this.heading,
      subhead: subhead ?? this.subhead,
      title: title ?? this.title,
      field: field ?? this.field,
      row: row ?? this.row,
      rowStrong: rowStrong ?? this.rowStrong,
      control: control ?? this.control,
      secondary: secondary ?? this.secondary,
      small: small ?? this.small,
      section: section ?? this.section,
    );
  }

  @override
  QuoinType lerp(QuoinType? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return QuoinType(
      display: l(display, other.display),
      displayTail: l(displayTail, other.displayTail),
      heading: l(heading, other.heading),
      subhead: l(subhead, other.subhead),
      title: l(title, other.title),
      field: l(field, other.field),
      row: l(row, other.row),
      rowStrong: l(rowStrong, other.rowStrong),
      control: l(control, other.control),
      secondary: l(secondary, other.secondary),
      small: l(small, other.small),
      section: l(section, other.section),
    );
  }
}

extension QuoinMono on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  TextStyle get mono => copyWith(
    fontFamily: 'GeistMono',
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
