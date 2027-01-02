import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/features/tax/presentation/widgets/territory_names.dart';

/// A core citation in the app's language. [place] is only for a screen that
/// does not name the territory already.
String citationText(
  AppLocalizations l10n,
  QuoinFormat format,
  Citation citation, {
  Territory? place,
}) {
  final texts = [
    for (final (i, ref) in citation.indexed)
      _worded(
        l10n,
        format,
        ref,
        _cited(
          l10n,
          ref,
          sameNorm: i > 0 && citation[i - 1].norm == ref.norm,
          place: place,
        ),
      ),
  ];
  return texts.reduce(l10n.citationAlso);
}

/// A state norm belongs to no territory, so it never takes a place.
bool _hasPlace(NormKind kind) => switch (kind) {
  NormKind.nf || NormKind.df || NormKind.dfLeg || NormKind.lf => true,
  NormKind.ley || NormKind.dgt => false,
};

String _norm(AppLocalizations l10n, Norm norm) =>
    l10n.citationNorm(norm.kind.code, norm.number);

String _cited(
  AppLocalizations l10n,
  LegalReference ref, {
  required bool sameNorm,
  required Territory? place,
}) {
  final norm = _norm(l10n, ref.norm);
  if (ref.provisions.isEmpty) return norm;

  final numbers = [
    for (final p in ref.provisions)
      if (p is Article) p.number,
  ];
  final label = sameNorm ? l10n.citationMoreArticles : l10n.citationArticles;
  final provisions = _list(l10n, [
    if (numbers.isNotEmpty) label(numbers.length, _list(l10n, numbers)),
    for (final p in ref.provisions)
      if (p is Additional) l10n.citationAdditional(p.number),
  ]);
  if (sameNorm) return provisions;
  return place != null && _hasPlace(ref.norm.kind)
      ? l10n.citationOfPlace(provisions, norm, taxTerritoryName(l10n, place))
      : l10n.citationOf(provisions, norm);
}

String _list(AppLocalizations l10n, List<String> items) {
  if (items.length == 1) return items.single;
  final first = items.take(items.length - 1).reduce(l10n.citationListNext);
  return l10n.citationListLast(first, items.last);
}

/// One whole template per combination the core uses, so each language orders
/// its own sentence. A new combination throws here until it has one.
String _worded(
  AppLocalizations l10n,
  QuoinFormat format,
  LegalReference ref,
  String cited,
) {
  String? day(String? date) =>
      date == null ? null : format.day(CalendarDate.parse(date));
  final bulletin = switch (ref.bulletin) {
    null => null,
    Bulletin(:final name, number: null, :final date) =>
      l10n.citationBulletinUnnumbered(name.code, day(date)!),
    Bulletin(:final name, :final number?, :final date) => l10n.citationBulletin(
      name.code,
      number,
      day(date)!,
    ),
  };

  return switch ((ref.wording, day(ref.from), day(ref.to), bulletin)) {
    (null, null, null, null) => cited,
    (null, null, null, final bulletin?) => l10n.citationPublished(
      cited,
      bulletin,
    ),
    (null, final from?, null, null) => l10n.citationEffectiveFrom(cited, from),
    (WordingBy(:final norm, article: null), null, null, null) =>
      l10n.citationAmended(cited, _norm(l10n, norm)),
    (WordingBy(:final norm, article: null), null, null, final bulletin?) =>
      l10n.citationAmendedPublished(cited, _norm(l10n, norm), bulletin),
    (WordingBy(:final norm, article: null), final from?, null, null) =>
      l10n.citationAmendedFrom(cited, _norm(l10n, norm), from),
    (WordingBy(:final norm, :final article?), final from?, null, null) =>
      l10n.citationAmendedByArticleFrom(
        cited,
        _norm(l10n, norm),
        article,
        from,
      ),
    (WordingBefore(:final norm), null, final to?, null) =>
      l10n.citationBeforeUntil(cited, _norm(l10n, norm), to),
    (OriginalWording(), null, final to?, final bulletin?) =>
      l10n.citationOriginalUntil(cited, bulletin, to),
    _ => throw StateError('No citation template for $cited'),
  };
}
