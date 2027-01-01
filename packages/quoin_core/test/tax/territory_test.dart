import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

// The decrees' tables, typed again from them, by year of purchase from 1994.
const _sales2021 = [
  '1.645',
  '1.747',
  '1.682',
  '1.645',
  '1.608',
  '1.564',
  '1.511',
  '1.455',
  '1.404',
  '1.365',
  '1.325',
  '1.283',
  '1.240',
  '1.206',
  '1.159',
  '1.155',
  '1.136',
  '1.102',
  '1.077',
  '1.060',
  '1.059',
  '1.059',
  '1.059',
  '1.038',
  '1.022',
  '1.012',
  '1.012',
  '1.000',
];
const _sales2022 = [
  '1.700',
  '1.805',
  '1.739',
  '1.700',
  '1.662',
  '1.617',
  '1.562',
  '1.504',
  '1.451',
  '1.411',
  '1.370',
  '1.326',
  '1.282',
  '1.247',
  '1.198',
  '1.194',
  '1.174',
  '1.139',
  '1.113',
  '1.096',
  '1.094',
  '1.094',
  '1.094',
  '1.073',
  '1.056',
  '1.046',
  '1.046',
  '1.020',
  '1.000',
];
const _sales2023 = [
  '1.908',
  '2.026',
  '1.952',
  '1.908',
  '1.866',
  '1.815',
  '1.753',
  '1.688',
  '1.628',
  '1.584',
  '1.537',
  '1.488',
  '1.439',
  '1.399',
  '1.344',
  '1.340',
  '1.318',
  '1.279',
  '1.250',
  '1.230',
  '1.228',
  '1.228',
  '1.228',
  '1.204',
  '1.185',
  '1.174',
  '1.174',
  '1.139',
  '1.048',
  '1.000',
];
const _sales2024 = [
  '1.945',
  '2.066',
  '1.989',
  '1.945',
  '1.902',
  '1.850',
  '1.787',
  '1.721',
  '1.660',
  '1.614',
  '1.567',
  '1.517',
  '1.467',
  '1.426',
  '1.370',
  '1.366',
  '1.344',
  '1.303',
  '1.274',
  '1.254',
  '1.252',
  '1.252',
  '1.252',
  '1.228',
  '1.208',
  '1.197',
  '1.197',
  '1.161',
  '1.074',
  '1.036',
  '1.000',
];
const _sales2025 = [
  '1.969',
  '2.091',
  '2.014',
  '1.969',
  '1.925',
  '1.873',
  '1.809',
  '1.742',
  '1.680',
  '1.634',
  '1.586',
  '1.536',
  '1.485',
  '1.444',
  '1.387',
  '1.383',
  '1.360',
  '1.319',
  '1.290',
  '1.270',
  '1.268',
  '1.268',
  '1.267',
  '1.243',
  '1.223',
  '1.212',
  '1.212',
  '1.175',
  '1.088',
  '1.050',
  '1.018',
  '1.000',
];
const _sales2026 = [
  '2.030',
  '2.156',
  '2.076',
  '2.030',
  '1.985',
  '1.931',
  '1.866',
  '1.796',
  '1.732',
  '1.685',
  '1.635',
  '1.583',
  '1.531',
  '1.489',
  '1.430',
  '1.426',
  '1.402',
  '1.360',
  '1.330',
  '1.309',
  '1.307',
  '1.307',
  '1.307',
  '1.281',
  '1.261',
  '1.249',
  '1.249',
  '1.212',
  '1.121',
  '1.082',
  '1.050',
  '1.020',
  '1.000',
];

const _sales2027 = [
  '2.123',
  '2.255',
  '2.172',
  '2.123',
  '2.076',
  '2.019',
  '1.951',
  '1.878',
  '1.812',
  '1.762',
  '1.710',
  '1.656',
  '1.601',
  '1.557',
  '1.496',
  '1.492',
  '1.467',
  '1.423',
  '1.391',
  '1.369',
  '1.367',
  '1.367',
  '1.367',
  '1.340',
  '1.319',
  '1.306',
  '1.306',
  '1.267',
  '1.173',
  '1.132',
  '1.098',
  '1.066',
  '1.031',
  '1.000',
];

Map<int, String> _byYear(List<String> column) =>
    {for (var i = 0; i < column.length; i++) 1994 + i: column[i]};

void main() {
  final rules = territoryRules(Territory.bizkaia);

  test(
      'Bizkaia carries losses four years and notices crypto for twelve '
      'months', () {
    expect(rules.lossCarryforwardYears, 4);
    expect(
      rules.unlistedNotice.assetClass,
      RepurchaseAssetClass.fungibleCrypto,
    );
    expect(rules.unlistedNotice.windowMonths, 12);
  });

  test(
      'Bizkaia repurchase rules: Art. 43.g for listed securities, Art. 43.i '
      'for crypto from 2025', () {
    expect(
      [
        for (final r in rules.repurchase)
          (
            r.assetClass,
            r.windowMonths,
            r.acquisitions,
            r.from,
            r.to,
            r.source,
          ),
      ],
      [
        (
          RepurchaseAssetClass.listedSecurity,
          2,
          RepurchaseAcquisitions.all,
          null,
          null,
          'Art. 43.g NF 13/2013 de Bizkaia',
        ),
        (
          RepurchaseAssetClass.fungibleCrypto,
          2,
          RepurchaseAcquisitions.all,
          '2025-01-01',
          null,
          'Art. 43.i NF 13/2013, redacción de la NF 6/2025, de 12 de '
              'diciembre (BOB 15/12/2025)',
        ),
      ],
    );
  });

  test('Bizkaia values a swap at the greater side, with no bounds', () {
    expect(
      [for (final r in rules.swapValuation) (r.from, r.to, r.source)],
      [
        (
          null,
          null,
          'Arts. 47.1.i, 45.1 y 45.3 NF 13/2013 de Bizkaia; '
              'Art. 47.1.p, redacción de la NF 6/2025',
        ),
      ],
    );
  });

  test('Bizkaia 2026 savings scale', () {
    final scale = getTaxScale(Territory.bizkaia, 2026)!;
    expect(
      scale.source,
      'Art. 76 NF 13/2013 de Bizkaia, redacción NF 2/2025, efectos 1-1-2026',
    );
    expect(
      [for (final b in scale.brackets) (b.from, b.to, b.rate)],
      [
        ('0', '7500', '0.19'),
        ('7500', '15000', '0.20'),
        ('15000', '30000', '0.22'),
        ('30000', '50000', '0.24'),
        ('50000', '90000', '0.255'),
        ('90000', '120000', '0.26'),
        ('120000', '240000', '0.265'),
        ('240000', '300000', '0.27'),
        ('300000', null, '0.28'),
      ],
    );
  });

  test(
      'Bizkaia keeps its two savings pools apart and exempts stock '
      'dividends up to 1500', () {
    expect(rules.crossOffsetLimit, '0');
    final exemption = rules.dividendExemption!;
    expect(exemption.limit, '1500');
    expect(exemption.excludesCollectiveInvestment, isTrue);
    expect(exemption.source, 'Art. 9.24 NF 13/2013 de Bizkaia');
  });

  test('Bizkaia 2025 savings scale, before NF 2/2025', () {
    final scale = getTaxScale(Territory.bizkaia, 2025)!;
    expect(scale.year, 2025);
    expect(
      scale.source,
      'Art. 76 NF 13/2013 de Bizkaia, redacción anterior a la NF 2/2025, '
      'vigente hasta 31-12-2025',
    );
    expect(
      [for (final b in scale.brackets) (b.from, b.to, b.rate)],
      [
        ('0', '2500', '0.20'),
        ('2500', '10000', '0.21'),
        ('10000', '15000', '0.22'),
        ('15000', '30000', '0.23'),
        ('30000', null, '0.25'),
      ],
    );
  });

  test(
      'the scale in force is the latest not after the year, and none '
      'before the first', () {
    expect(getTaxScale(Territory.bizkaia, 2024), isNull);
    expect(getTaxScale(Territory.bizkaia, 2026)!.year, 2026);
    expect(getTaxScale(Territory.bizkaia, 2030)!.year, 2026);
  });

  group('régimen común', () {
    final comun = territoryRules(Territory.comun);

    test('Canarias is régimen común on its own clock', () {
      final canarias = jurisdictionOf(Residence.canarias);
      expect(canarias.territory, Territory.comun);
      expect(canarias.zone, 'Atlantic/Canary');
      expect(jurisdictionOf(Residence.comun).zone, 'Europe/Madrid');
    });

    test('art. 33.5.f for listed securities only, no rule for crypto', () {
      expect(
        [
          for (final r in comun.repurchase)
            (r.assetClass, r.windowMonths, r.from, r.to, r.source),
        ],
        [
          (
            RepurchaseAssetClass.listedSecurity,
            2,
            null,
            null,
            'Art. 33.5.f Ley 35/2006 del IRPF',
          ),
        ],
      );
      expect(comun.unlistedNotice.windowMonths, 12);
    });

    test('crosses the pools up to 25%, carries four years, no exemption', () {
      expect(comun.crossOffsetLimit, '0.25');
      expect(comun.lossCarryforwardYears, 4);
      expect(comun.dividendExemption, isNull);
      expect(comun.citations.gainsCarryforward, 'art. 49.1.b LIRPF');
    });

    test('the Ley 7/2024 scale from 2025 and none before', () {
      expect(getTaxScale(Territory.comun, 2024), isNull);
      expect(
        [
          for (final b in getTaxScale(Territory.comun, 2026)!.brackets)
            (b.from, b.to, b.rate),
        ],
        [
          ('0', '6000', '0.19'),
          ('6000', '50000', '0.21'),
          ('50000', '200000', '0.23'),
          ('200000', '300000', '0.27'),
          ('300000', null, '0.30'),
        ],
      );
    });
  });

  group('coefficients', () {
    test(
        'each Basque territory carries the tables for sales from 2021 to '
        '2027, with its own decree', () {
      final sources = {
        Territory.bizkaia: [
          'DF 108/2020 de Bizkaia, art. 1 (BOB 18/12/2020)',
          'DF 150/2021 de Bizkaia, art. 1 (BOB n.º 236, 10/12/2021)',
          'DF 141/2022 de Bizkaia, art. 1 (BOB n.º 234, 12/12/2022)',
          'DF 178/2023 de Bizkaia, art. 1 (BOB n.º 232, 4/12/2023)',
          'DF 125/2024 de Bizkaia, art. 1 (BOB n.º 241, 16/12/2024)',
          'DF 115/2025 de Bizkaia, art. 1 (BOB n.º 239, 15/12/2025)',
          'DF 102/2026 de Bizkaia, art. 1 (BOB n.º 239, 14/12/2026)',
        ],
        Territory.gipuzkoa: [
          'DF 33/2020 de Gipuzkoa, art. 1 (BOG 28/12/2020)',
          'DF 15/2021 de Gipuzkoa, DA 1.ª (BOG 30/12/2021)',
          'DF 23/2022 de Gipuzkoa, DA 1.ª (BOG 28/12/2022)',
          'DF 58/2023 de Gipuzkoa, DA 1.ª (BOG 29/12/2023)',
          'DF 61/2024 de Gipuzkoa, DA 1.ª (BOG 30/12/2024)',
          'DF 27/2025 de Gipuzkoa, DA 1.ª (BOG n.º 249, 30/12/2025)',
          'DF 27/2026 de Gipuzkoa, DA 1.ª (BOG n.º 249, 31/12/2026)',
        ],
        Territory.alava: [
          'DF 1/2021 de Álava, art. 1 (BOTHA n.º 7, 20/1/2021)',
          'DF 3/2022 de Álava, art. 1 (BOTHA n.º 8, 19/1/2022)',
          'DF 1/2023 de Álava, art. 1 (BOTHA 2023)',
          'DF 51/2023 de Álava, art. 1 (BOTHA n.º 150, 29/12/2023)',
          'DF 27/2024 de Álava, art. 1 (BOTHA 30/12/2024)',
          'DF 41/2025 de Álava, art. 1 (BOTHA n.º 146, 26/12/2025)',
          'DF 51/2026 de Álava, art. 1 (BOTHA n.º 151, 30/12/2026)',
        ],
      };
      const columns = [
        _sales2021,
        _sales2022,
        _sales2023,
        _sales2024,
        _sales2025,
        _sales2026,
        _sales2027,
      ];
      for (final MapEntry(key: territory, value: decrees) in sources.entries) {
        final tables = territoryRules(territory).acquisitionCoefficients;
        expect(
          [for (final t in tables) (t.saleYear, t.source)],
          [for (var i = 0; i < columns.length; i++) (2021 + i, decrees[i])],
        );
        for (var i = 0; i < columns.length; i++) {
          expect(tables[i].coefficients, _byYear(columns[i]));
        }
      }
      expect(
          territoryRules(Territory.navarra).acquisitionCoefficients, isEmpty);
      expect(territoryRules(Territory.comun).acquisitionCoefficients, isEmpty);
    });

    final bizkaia = jurisdictionOf(Residence.bizkaia);
    DateTime at(String iso) => DateTime.parse(iso);

    test('reads the sale year\'s table at the lot\'s year, in Madrid', () {
      expect(
        acquisitionCoefficient(
            bizkaia, at('2026-03-02T10:00:00Z'), at('2025-06-02T10:00:00Z')),
        '1.020',
      );
      expect(
        acquisitionCoefficient(
            bizkaia, at('2025-12-31T23:30:00Z'), at('2024-12-31T23:30:00Z')),
        '1.020',
      );
      expect(
        acquisitionCoefficient(
            bizkaia, at('2027-03-02T10:00:00Z'), at('2026-06-02T10:00:00Z')),
        '1.031',
      );
    });

    test(
        '1994 and before share one coefficient; 31 December 1994 takes '
        '1995\'s', () {
      final sale = at('2026-03-02T10:00:00Z');
      expect(acquisitionCoefficient(bizkaia, sale, at('1990-05-10T10:00:00Z')),
          '2.030');
      expect(acquisitionCoefficient(bizkaia, sale, at('1994-12-30T10:00:00Z')),
          '2.030');
      expect(acquisitionCoefficient(bizkaia, sale, at('1994-12-31T10:00:00Z')),
          '2.156');

      final sale2027 = at('2027-03-02T10:00:00Z');
      expect(
          acquisitionCoefficient(bizkaia, sale2027, at('1994-12-30T10:00:00Z')),
          '2.123');
      expect(
          acquisitionCoefficient(bizkaia, sale2027, at('1994-12-31T10:00:00Z')),
          '2.255');
    });

    test(
        'no coefficient for a year with no table, nor where the territory '
        'has none', () {
      expect(
        acquisitionCoefficient(
            bizkaia, at('2028-03-02T10:00:00Z'), at('2025-06-02T10:00:00Z')),
        isNull,
      );
      expect(
        acquisitionCoefficient(jurisdictionOf(Residence.navarra),
            at('2026-03-02T10:00:00Z'), at('2020-06-02T10:00:00Z')),
        isNull,
      );
      final missing = costUpdateFor(Territory.bizkaia, 2028)!;
      expect((missing.saleYear, missing.source), (2028, null));
      final before = costUpdateFor(Territory.bizkaia, 2020)!;
      expect((before.saleYear, before.source), (2020, null));
      expect(
        costUpdateFor(Territory.bizkaia, 2021)!.source,
        'DF 108/2020 de Bizkaia, art. 1 (BOB 18/12/2020)',
      );
      expect(costUpdateFor(Territory.navarra, 2026), isNull);
    });
  });

  group('Gipuzkoa, Álava and Navarra', () {
    test('each foral residence is its own territory, in Madrid', () {
      for (final (residence, territory) in [
        (Residence.gipuzkoa, Territory.gipuzkoa),
        (Residence.alava, Territory.alava),
        (Residence.navarra, Territory.navarra),
      ]) {
        final j = jurisdictionOf(residence);
        expect((j.territory, j.zone), (territory, 'Europe/Madrid'));
      }
    });

    test('Gipuzkoa and Álava follow Bizkaia under their own norms', () {
      for (final (territory, g, i, div) in [
        (
          Territory.gipuzkoa,
          'Art. 43.g NF 3/2014 de Gipuzkoa',
          'Art. 43.i NF 3/2014, redacción de la NF 2/2025 de Gipuzkoa',
          'Art. 9.24 NF 3/2014 de Gipuzkoa',
        ),
        (
          Territory.alava,
          'Art. 43.g NF 33/2013 de Álava',
          'Art. 43.i NF 33/2013, redacción de la NF 21/2025 de Álava',
          'Art. 9.24 NF 33/2013 de Álava',
        ),
      ]) {
        final r = territoryRules(territory);
        expect(
          [
            for (final x in r.repurchase)
              (x.assetClass, x.windowMonths, x.from, x.source)
          ],
          [
            (RepurchaseAssetClass.listedSecurity, 2, null, g),
            (RepurchaseAssetClass.fungibleCrypto, 2, '2025-01-01', i),
          ],
        );
        expect(r.crossOffsetLimit, '0');
        expect(r.lossCarryforwardYears, 4);
        expect((r.dividendExemption!.limit, r.dividendExemption!.source),
            ('1500', div));
        expect(
          [for (final s in r.savingsScales) (s.year, s.brackets.length)],
          [(2025, 5), (2026, 9)],
        );
      }
    });

    test(
        'Navarra: art. 39.6.f for listed securities, pools crossing up to '
        '25%, no exemption, its own scale', () {
      final r = territoryRules(Territory.navarra);
      expect(
        [
          for (final x in r.repurchase) (x.assetClass, x.windowMonths, x.source)
        ],
        [
          (
            RepurchaseAssetClass.listedSecurity,
            2,
            'Art. 39.6.f DFLeg 4/2008 de Navarra',
          ),
        ],
      );
      expect(r.crossOffsetLimit, '0.25');
      expect(r.lossCarryforwardYears, 4);
      expect(r.dividendExemption, isNull);
      expect(
          r.swapValuation.single.source, 'Art. 43.1.h DFLeg 4/2008 de Navarra');
      final scale = getTaxScale(Territory.navarra, 2026)!;
      expect(scale.year, 2025);
      expect(
        [for (final b in scale.brackets) (b.from, b.to, b.rate)],
        [
          ('0', '6000', '0.20'),
          ('6000', '10000', '0.22'),
          ('10000', '15000', '0.24'),
          ('15000', '200000', '0.26'),
          ('200000', '300000', '0.27'),
          ('300000', null, '0.28'),
        ],
      );
    });
  });
}
