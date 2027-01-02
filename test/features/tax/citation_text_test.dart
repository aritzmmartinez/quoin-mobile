import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/features/tax/presentation/widgets/citation_text.dart';
import 'package:quoin_core/quoin_core.dart';

const _expected = <Territory, Map<String, Map<String, String>>>{
  Territory.bizkaia: {
    'citations.repurchase': {
      'es': 'Art. 43 NF 13/2013',
      'en': 'Art. 43, NF 13/2013',
    },
    'citations.incomeCarryforward': {
      'es': 'Art. 66.1.a NF 13/2013',
      'en': 'Art. 66.1.a, NF 13/2013',
    },
    'citations.gainsCarryforward': {
      'es': 'Art. 66.1.b NF 13/2013',
      'en': 'Art. 66.1.b, NF 13/2013',
    },
    'scale 2025': {
      'es': 'Art. 76 NF 13/2013, redacción anterior a la NF 2/2025, vigente hasta el 31 dic 2025',
      'en': 'Art. 76, NF 13/2013, wording before NF 2/2025, in force until Dec 31, 2025',
    },
    'scale 2026': {
      'es': 'Art. 76 NF 13/2013, redacción de la NF 2/2025, con efectos desde el 1 ene 2026',
      'en': 'Art. 76, NF 13/2013, as amended by NF 2/2025, effective from Jan 1, 2026',
    },
    'repurchase listed-security': {
      'es': 'Art. 43.g NF 13/2013',
      'en': 'Art. 43.g, NF 13/2013',
    },
    'repurchase fungible-crypto': {
      'es': 'Art. 43.i NF 13/2013, redacción de la NF 6/2025 (BOB 15 dic 2025)',
      'en': 'Art. 43.i, NF 13/2013, as amended by NF 6/2025 (BOB Dec 15, 2025)',
    },
    'swap 0': {
      'es': 'Arts. 47.1.i, 45.1 y 45.3 NF 13/2013; art. 47.1.p, redacción de la NF 6/2025',
      'en': 'Arts. 47.1.i, 45.1 and 45.3, NF 13/2013; art. 47.1.p, as amended by NF 6/2025',
    },
    'exemption': {'es': 'Art. 9.24 NF 13/2013', 'en': 'Art. 9.24, NF 13/2013'},
    'coefficients 2021': {
      'es': 'Art. 1 DF 108/2020 (BOB 18 dic 2020)',
      'en': 'Art. 1, DF 108/2020 (BOB Dec 18, 2020)',
    },
    'coefficients 2022': {
      'es': 'Art. 1 DF 150/2021 (BOB n.º 236, 10 dic 2021)',
      'en': 'Art. 1, DF 150/2021 (BOB no. 236, Dec 10, 2021)',
    },
    'coefficients 2023': {
      'es': 'Art. 1 DF 141/2022 (BOB n.º 234, 12 dic 2022)',
      'en': 'Art. 1, DF 141/2022 (BOB no. 234, Dec 12, 2022)',
    },
    'coefficients 2024': {
      'es': 'Art. 1 DF 178/2023 (BOB n.º 232, 4 dic 2023)',
      'en': 'Art. 1, DF 178/2023 (BOB no. 232, Dec 4, 2023)',
    },
    'coefficients 2025': {
      'es': 'Art. 1 DF 125/2024 (BOB n.º 241, 16 dic 2024)',
      'en': 'Art. 1, DF 125/2024 (BOB no. 241, Dec 16, 2024)',
    },
    'coefficients 2026': {
      'es': 'Art. 1 DF 115/2025 (BOB n.º 239, 15 dic 2025)',
      'en': 'Art. 1, DF 115/2025 (BOB no. 239, Dec 15, 2025)',
    },
    'coefficients 2027': {
      'es': 'Art. 1 DF 102/2026 (BOB n.º 239, 14 dic 2026)',
      'en': 'Art. 1, DF 102/2026 (BOB no. 239, Dec 14, 2026)',
    },
  },
  Territory.gipuzkoa: {
    'citations.repurchase': {
      'es': 'Art. 43 NF 3/2014',
      'en': 'Art. 43, NF 3/2014',
    },
    'citations.incomeCarryforward': {
      'es': 'Art. 66 NF 3/2014',
      'en': 'Art. 66, NF 3/2014',
    },
    'citations.gainsCarryforward': {
      'es': 'Art. 66 NF 3/2014',
      'en': 'Art. 66, NF 3/2014',
    },
    'scale 2025': {
      'es': 'Art. 76 NF 3/2014, redacción anterior a la NF 1/2025, vigente hasta el 31 dic 2025',
      'en': 'Art. 76, NF 3/2014, wording before NF 1/2025, in force until Dec 31, 2025',
    },
    'scale 2026': {
      'es': 'Art. 76.1 NF 3/2014, redacción de la NF 1/2025 (art. 13.Tres), con efectos desde el 1 ene 2026',
      'en': 'Art. 76.1, NF 3/2014, as amended by NF 1/2025 (art. 13.Tres), effective from Jan 1, 2026',
    },
    'repurchase listed-security': {
      'es': 'Art. 43.g NF 3/2014',
      'en': 'Art. 43.g, NF 3/2014',
    },
    'repurchase fungible-crypto': {
      'es': 'Art. 43.i NF 3/2014, redacción de la NF 2/2025',
      'en': 'Art. 43.i, NF 3/2014, as amended by NF 2/2025',
    },
    'swap 0': {
      'es': 'Art. 47.1 NF 3/2014; art. 47.1.e, con efectos desde el 1 ene 2025',
      'en': 'Art. 47.1, NF 3/2014; art. 47.1.e, effective from Jan 1, 2025',
    },
    'exemption': {'es': 'Art. 9.24 NF 3/2014', 'en': 'Art. 9.24, NF 3/2014'},
    'coefficients 2021': {
      'es': 'Art. 1 DF 33/2020 (BOG 28 dic 2020)',
      'en': 'Art. 1, DF 33/2020 (BOG Dec 28, 2020)',
    },
    'coefficients 2022': {
      'es': 'DA 1.ª DF 15/2021 (BOG 30 dic 2021)',
      'en': 'Additional provision 1, DF 15/2021 (BOG Dec 30, 2021)',
    },
    'coefficients 2023': {
      'es': 'DA 1.ª DF 23/2022 (BOG 28 dic 2022)',
      'en': 'Additional provision 1, DF 23/2022 (BOG Dec 28, 2022)',
    },
    'coefficients 2024': {
      'es': 'DA 1.ª DF 58/2023 (BOG 29 dic 2023)',
      'en': 'Additional provision 1, DF 58/2023 (BOG Dec 29, 2023)',
    },
    'coefficients 2025': {
      'es': 'DA 1.ª DF 61/2024 (BOG 30 dic 2024)',
      'en': 'Additional provision 1, DF 61/2024 (BOG Dec 30, 2024)',
    },
    'coefficients 2026': {
      'es': 'DA 1.ª DF 27/2025 (BOG n.º 249, 30 dic 2025)',
      'en': 'Additional provision 1, DF 27/2025 (BOG no. 249, Dec 30, 2025)',
    },
    'coefficients 2027': {
      'es': 'DA 1.ª DF 27/2026 (BOG n.º 249, 31 dic 2026)',
      'en': 'Additional provision 1, DF 27/2026 (BOG no. 249, Dec 31, 2026)',
    },
  },
  Territory.alava: {
    'citations.repurchase': {
      'es': 'Art. 43 NF 33/2013',
      'en': 'Art. 43, NF 33/2013',
    },
    'citations.incomeCarryforward': {
      'es': 'Art. 66 NF 33/2013',
      'en': 'Art. 66, NF 33/2013',
    },
    'citations.gainsCarryforward': {
      'es': 'Art. 66 NF 33/2013',
      'en': 'Art. 66, NF 33/2013',
    },
    'scale 2025': {
      'es': 'Art. 76 NF 33/2013, redacción original (BOTHA n.º 140, 9 dic 2013), vigente hasta el 31 dic 2025',
      'en': 'Art. 76, NF 33/2013, original wording (BOTHA no. 140, Dec 9, 2013), in force until Dec 31, 2025',
    },
    'scale 2026': {
      'es': 'Art. 76.1 NF 33/2013, redacción de la NF 3/2025 (art. 11.Cuatro), con efectos desde el 1 ene 2026',
      'en': 'Art. 76.1, NF 33/2013, as amended by NF 3/2025 (art. 11.Cuatro), effective from Jan 1, 2026',
    },
    'repurchase listed-security': {
      'es': 'Art. 43.g NF 33/2013',
      'en': 'Art. 43.g, NF 33/2013',
    },
    'repurchase fungible-crypto': {
      'es': 'Art. 43.i NF 33/2013, redacción de la NF 21/2025',
      'en': 'Art. 43.i, NF 33/2013, as amended by NF 21/2025',
    },
    'swap 0': {
      'es': 'Art. 47.1.i NF 33/2013; art. 47.1.p, con efectos desde el 1 ene 2025',
      'en': 'Art. 47.1.i, NF 33/2013; art. 47.1.p, effective from Jan 1, 2025',
    },
    'exemption': {'es': 'Art. 9.24 NF 33/2013', 'en': 'Art. 9.24, NF 33/2013'},
    'coefficients 2021': {
      'es': 'Art. 1 DF 1/2021 (BOTHA n.º 7, 20 ene 2021)',
      'en': 'Art. 1, DF 1/2021 (BOTHA no. 7, Jan 20, 2021)',
    },
    'coefficients 2022': {
      'es': 'Art. 1 DF 3/2022 (BOTHA n.º 8, 19 ene 2022)',
      'en': 'Art. 1, DF 3/2022 (BOTHA no. 8, Jan 19, 2022)',
    },
    'coefficients 2023': {
      'es': 'Art. 1 DF 1/2023 (BOTHA n.º 10, 25 ene 2023)',
      'en': 'Art. 1, DF 1/2023 (BOTHA no. 10, Jan 25, 2023)',
    },
    'coefficients 2024': {
      'es': 'Art. 1 DF 51/2023 (BOTHA n.º 150, 29 dic 2023)',
      'en': 'Art. 1, DF 51/2023 (BOTHA no. 150, Dec 29, 2023)',
    },
    'coefficients 2025': {
      'es': 'Art. 1 DF 27/2024 (BOTHA 30 dic 2024)',
      'en': 'Art. 1, DF 27/2024 (BOTHA Dec 30, 2024)',
    },
    'coefficients 2026': {
      'es': 'Art. 1 DF 41/2025 (BOTHA n.º 146, 26 dic 2025)',
      'en': 'Art. 1, DF 41/2025 (BOTHA no. 146, Dec 26, 2025)',
    },
    'coefficients 2027': {
      'es': 'Art. 1 DF 51/2026 (BOTHA n.º 151, 30 dic 2026)',
      'en': 'Art. 1, DF 51/2026 (BOTHA no. 151, Dec 30, 2026)',
    },
  },
  Territory.navarra: {
    'citations.repurchase': {
      'es': 'Art. 39.6 DFLeg 4/2008',
      'en': 'Art. 39.6, DFLeg 4/2008',
    },
    'citations.incomeCarryforward': {
      'es': 'Arts. 54.2 y 54.3 DFLeg 4/2008',
      'en': 'Arts. 54.2 and 54.3, DFLeg 4/2008',
    },
    'citations.gainsCarryforward': {
      'es': 'Arts. 54.2 y 54.3 DFLeg 4/2008',
      'en': 'Arts. 54.2 and 54.3, DFLeg 4/2008',
    },
    'scale 2025': {
      'es': 'Art. 60 DFLeg 4/2008, redacción de la LF 36/2022',
      'en': 'Art. 60, DFLeg 4/2008, as amended by LF 36/2022',
    },
    'repurchase listed-security': {
      'es': 'Art. 39.6.f DFLeg 4/2008',
      'en': 'Art. 39.6.f, DFLeg 4/2008',
    },
    'swap 0': {
      'es': 'Art. 43.1.h DFLeg 4/2008',
      'en': 'Art. 43.1.h, DFLeg 4/2008',
    },
  },
  Territory.comun: {
    'citations.repurchase': {
      'es': 'Art. 33.5 Ley 35/2006',
      'en': 'Art. 33.5, Ley 35/2006',
    },
    'citations.incomeCarryforward': {
      'es': 'Art. 49.1.a Ley 35/2006',
      'en': 'Art. 49.1.a, Ley 35/2006',
    },
    'citations.gainsCarryforward': {
      'es': 'Art. 49.1.b Ley 35/2006',
      'en': 'Art. 49.1.b, Ley 35/2006',
    },
    'scale 2025': {
      'es': 'Arts. 66.1 y 76 Ley 35/2006, redacción de la Ley 7/2024, con efectos desde el 1 ene 2025',
      'en': 'Arts. 66.1 and 76, Ley 35/2006, as amended by Ley 7/2024, effective from Jan 1, 2025',
    },
    'repurchase listed-security': {
      'es': 'Art. 33.5.f Ley 35/2006',
      'en': 'Art. 33.5.f, Ley 35/2006',
    },
    'swap 0': {
      'es': 'Art. 37.1.h Ley 35/2006; DGT V0999-18',
      'en': 'Art. 37.1.h, Ley 35/2006; DGT V0999-18',
    },
  },
};

/// The repurchase rules where the screen does not name the territory.
const _withPlace = <Territory, List<Map<String, String>>>{
  Territory.bizkaia: [
    {
      'es': 'Art. 43.g NF 13/2013 de Bizkaia',
      'en': 'Art. 43.g, NF 13/2013 (Bizkaia)',
    },
    {
      'es': 'Art. 43.i NF 13/2013 de Bizkaia, redacción de la NF 6/2025 (BOB 15 dic 2025)',
      'en': 'Art. 43.i, NF 13/2013 (Bizkaia), as amended by NF 6/2025 (BOB Dec 15, 2025)',
    },
  ],
  Territory.gipuzkoa: [
    {
      'es': 'Art. 43.g NF 3/2014 de Gipuzkoa',
      'en': 'Art. 43.g, NF 3/2014 (Gipuzkoa)',
    },
    {
      'es': 'Art. 43.i NF 3/2014 de Gipuzkoa, redacción de la NF 2/2025',
      'en': 'Art. 43.i, NF 3/2014 (Gipuzkoa), as amended by NF 2/2025',
    },
  ],
  Territory.alava: [
    {
      'es': 'Art. 43.g NF 33/2013 de Álava',
      'en': 'Art. 43.g, NF 33/2013 (Álava)',
    },
    {
      'es': 'Art. 43.i NF 33/2013 de Álava, redacción de la NF 21/2025',
      'en': 'Art. 43.i, NF 33/2013 (Álava), as amended by NF 21/2025',
    },
  ],
  Territory.navarra: [
    {
      'es': 'Art. 39.6.f DFLeg 4/2008 de Navarra',
      'en': 'Art. 39.6.f, DFLeg 4/2008 (Navarre)',
    },
  ],
  Territory.comun: [
    {'es': 'Art. 33.5.f Ley 35/2006', 'en': 'Art. 33.5.f, Ley 35/2006'},
  ],
};

Map<String, Citation> _citationsOf(Territory territory) {
  final rules = territoryRules(territory);
  return {
    'citations.repurchase': rules.citations.repurchase,
    'citations.incomeCarryforward': rules.citations.incomeCarryforward,
    'citations.gainsCarryforward': rules.citations.gainsCarryforward,
    for (final s in rules.savingsScales) 'scale ${s.year}': s.source,
    for (final r in rules.repurchase)
      'repurchase ${r.assetClass.code}': r.source,
    for (final (i, s) in rules.swapValuation.indexed) 'swap $i': s.source,
    if (rules.dividendExemption case final e?) 'exemption': e.source,
    for (final c in rules.acquisitionCoefficients)
      'coefficients ${c.saleYear}': c.source,
  };
}

String _text(Citation citation, String locale, [Territory? place]) =>
    citationText(
      lookupAppLocalizations(Locale(locale)),
      QuoinFormat(locale),
      citation,
      place: place,
    );

/// Every word an English citation may hold; the official names are not
/// translated.
final _english = {
  ...'Art Arts art arts and Additional provision as amended by'.split(' '),
  ...'wording before original in force until effective from no'.split(' '),
  ...'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split(' '),
  ...'Bizkaia Gipuzkoa Álava Navarre'.split(' '),
  ...'NF DF DFLeg LF Ley DGT BOB BOG BOTHA'.split(' '),
};

void main() {
  setUpAll(initializeDateFormatting);

  // The app's own list, so a language added without its texts here fails.
  for (final Locale(languageCode: locale)
      in AppLocalizations.supportedLocales) {
    for (final territory in Territory.values) {
      test('$locale: words every citation of ${territory.name}', () {
        expect(
          _citationsOf(territory).map((k, c) => MapEntry(k, _text(c, locale))),
          _expected[territory]!.map((k, t) => MapEntry(k, t[locale])),
        );
      });

      test('$locale: names ${territory.name} only when asked, and never with '
          'a state norm', () {
        expect(
          [
            for (final r in territoryRules(territory).repurchase)
              _text(r.source, locale, territory),
          ],
          [for (final t in _withPlace[territory]!) t[locale]],
        );
      });
    }
  }

  test('no Spanish word in any English citation', () {
    // "13.Tres" and "43.g" are numbers of an article, as the norm writes them.
    final numbers = RegExp(r'\d+(\.\w+)+|V\d+-\d+');
    final words = RegExp(r'\p{L}+', unicode: true);
    expect([
      for (final territory in Territory.values)
        for (final citation in _citationsOf(territory).values)
          for (final text in [
            _text(citation, 'en'),
            _text(citation, 'en', territory),
          ])
            for (final word in words.allMatches(text.replaceAll(numbers, '')))
              if (!_english.contains(word[0])) word[0],
    ], isEmpty);
  });

  test('a combination with no template throws instead of leaving a gap', () {
    const odd = LegalReference(
      [Article('1')],
      Norm(NormKind.nf, '1/2000'),
      from: '2025-01-01',
      to: '2025-12-31',
    );
    expect(() => _text([odd], 'es'), throwsStateError);
  });
}
