import '../domain/residence.dart';
import 'citation.dart';
import 'config.dart';

final class UnlistedNoticeRule {
  const UnlistedNoticeRule({
    required this.assetClass,
    required this.windowMonths,
  });

  final RepurchaseAssetClass assetClass;
  final int windowMonths;
}

final class DividendExemptionRule {
  const DividendExemptionRule({
    required this.limit,
    required this.excludesCollectiveInvestment,
    required this.source,
  });

  final String limit;
  final bool excludesCollectiveInvestment;
  final Citation source;
}

final class TerritoryCitations {
  const TerritoryCitations({
    required this.repurchase,
    required this.incomeCarryforward,
    required this.gainsCarryforward,
  });

  final Citation repurchase;
  final Citation incomeCarryforward;
  final Citation gainsCarryforward;
}

final class TerritoryRules {
  const TerritoryRules({
    required this.citations,
    required this.savingsScales,
    required this.repurchase,
    required this.swapValuation,
    required this.lossCarryforwardYears,
    required this.crossOffsetLimit,
    required this.dividendExemption,
    required this.unlistedNotice,
    required this.acquisitionCoefficients,
  });

  final TerritoryCitations citations;
  final List<SavingsBaseTaxScale> savingsScales;
  final List<RepurchaseRule> repurchase;
  final List<SwapValuationRule> swapValuation;
  final int lossCarryforwardYears;
  final String crossOffsetLimit;
  final DividendExemptionRule? dividendExemption;
  final UnlistedNoticeRule unlistedNotice;
  final List<AcquisitionCoefficientTable> acquisitionCoefficients;
}

// its own decree.
const _basqueCoefficients2021 = <int, String>{
  1994: '1.645',
  1995: '1.747',
  1996: '1.682',
  1997: '1.645',
  1998: '1.608',
  1999: '1.564',
  2000: '1.511',
  2001: '1.455',
  2002: '1.404',
  2003: '1.365',
  2004: '1.325',
  2005: '1.283',
  2006: '1.240',
  2007: '1.206',
  2008: '1.159',
  2009: '1.155',
  2010: '1.136',
  2011: '1.102',
  2012: '1.077',
  2013: '1.060',
  2014: '1.059',
  2015: '1.059',
  2016: '1.059',
  2017: '1.038',
  2018: '1.022',
  2019: '1.012',
  2020: '1.012',
  2021: '1.000',
};

const _basqueCoefficients2022 = <int, String>{
  1994: '1.700',
  1995: '1.805',
  1996: '1.739',
  1997: '1.700',
  1998: '1.662',
  1999: '1.617',
  2000: '1.562',
  2001: '1.504',
  2002: '1.451',
  2003: '1.411',
  2004: '1.370',
  2005: '1.326',
  2006: '1.282',
  2007: '1.247',
  2008: '1.198',
  2009: '1.194',
  2010: '1.174',
  2011: '1.139',
  2012: '1.113',
  2013: '1.096',
  2014: '1.094',
  2015: '1.094',
  2016: '1.094',
  2017: '1.073',
  2018: '1.056',
  2019: '1.046',
  2020: '1.046',
  2021: '1.020',
  2022: '1.000',
};

const _basqueCoefficients2023 = <int, String>{
  1994: '1.908',
  1995: '2.026',
  1996: '1.952',
  1997: '1.908',
  1998: '1.866',
  1999: '1.815',
  2000: '1.753',
  2001: '1.688',
  2002: '1.628',
  2003: '1.584',
  2004: '1.537',
  2005: '1.488',
  2006: '1.439',
  2007: '1.399',
  2008: '1.344',
  2009: '1.340',
  2010: '1.318',
  2011: '1.279',
  2012: '1.250',
  2013: '1.230',
  2014: '1.228',
  2015: '1.228',
  2016: '1.228',
  2017: '1.204',
  2018: '1.185',
  2019: '1.174',
  2020: '1.174',
  2021: '1.139',
  2022: '1.048',
  2023: '1.000',
};

const _basqueCoefficients2024 = <int, String>{
  1994: '1.945',
  1995: '2.066',
  1996: '1.989',
  1997: '1.945',
  1998: '1.902',
  1999: '1.850',
  2000: '1.787',
  2001: '1.721',
  2002: '1.660',
  2003: '1.614',
  2004: '1.567',
  2005: '1.517',
  2006: '1.467',
  2007: '1.426',
  2008: '1.370',
  2009: '1.366',
  2010: '1.344',
  2011: '1.303',
  2012: '1.274',
  2013: '1.254',
  2014: '1.252',
  2015: '1.252',
  2016: '1.252',
  2017: '1.228',
  2018: '1.208',
  2019: '1.197',
  2020: '1.197',
  2021: '1.161',
  2022: '1.074',
  2023: '1.036',
  2024: '1.000',
};

const _basqueCoefficients2025 = <int, String>{
  1994: '1.969',
  1995: '2.091',
  1996: '2.014',
  1997: '1.969',
  1998: '1.925',
  1999: '1.873',
  2000: '1.809',
  2001: '1.742',
  2002: '1.680',
  2003: '1.634',
  2004: '1.586',
  2005: '1.536',
  2006: '1.485',
  2007: '1.444',
  2008: '1.387',
  2009: '1.383',
  2010: '1.360',
  2011: '1.319',
  2012: '1.290',
  2013: '1.270',
  2014: '1.268',
  2015: '1.268',
  2016: '1.267',
  2017: '1.243',
  2018: '1.223',
  2019: '1.212',
  2020: '1.212',
  2021: '1.175',
  2022: '1.088',
  2023: '1.050',
  2024: '1.018',
  2025: '1.000',
};

const _basqueCoefficients2026 = <int, String>{
  1994: '2.030',
  1995: '2.156',
  1996: '2.076',
  1997: '2.030',
  1998: '1.985',
  1999: '1.931',
  2000: '1.866',
  2001: '1.796',
  2002: '1.732',
  2003: '1.685',
  2004: '1.635',
  2005: '1.583',
  2006: '1.531',
  2007: '1.489',
  2008: '1.430',
  2009: '1.426',
  2010: '1.402',
  2011: '1.360',
  2012: '1.330',
  2013: '1.309',
  2014: '1.307',
  2015: '1.307',
  2016: '1.307',
  2017: '1.281',
  2018: '1.261',
  2019: '1.249',
  2020: '1.249',
  2021: '1.212',
  2022: '1.121',
  2023: '1.082',
  2024: '1.050',
  2025: '1.020',
  2026: '1.000',
};

const _basqueCoefficients2027 = <int, String>{
  1994: '2.123',
  1995: '2.255',
  1996: '2.172',
  1997: '2.123',
  1998: '2.076',
  1999: '2.019',
  2000: '1.951',
  2001: '1.878',
  2002: '1.812',
  2003: '1.762',
  2004: '1.710',
  2005: '1.656',
  2006: '1.601',
  2007: '1.557',
  2008: '1.496',
  2009: '1.492',
  2010: '1.467',
  2011: '1.423',
  2012: '1.391',
  2013: '1.369',
  2014: '1.367',
  2015: '1.367',
  2016: '1.367',
  2017: '1.340',
  2018: '1.319',
  2019: '1.306',
  2020: '1.306',
  2021: '1.267',
  2022: '1.173',
  2023: '1.132',
  2024: '1.098',
  2025: '1.066',
  2026: '1.031',
  2027: '1.000',
};

const _basqueScaleUntil2025 = [
  TaxBracket('0', '2500', '0.20'),
  TaxBracket('2500', '10000', '0.21'),
  TaxBracket('10000', '15000', '0.22'),
  TaxBracket('15000', '30000', '0.23'),
  TaxBracket('30000', null, '0.25'),
];

const _basqueScaleFrom2026 = [
  TaxBracket('0', '7500', '0.19'),
  TaxBracket('7500', '15000', '0.20'),
  TaxBracket('15000', '30000', '0.22'),
  TaxBracket('30000', '50000', '0.24'),
  TaxBracket('50000', '90000', '0.255'),
  TaxBracket('90000', '120000', '0.26'),
  TaxBracket('120000', '240000', '0.265'),
  TaxBracket('240000', '300000', '0.27'),
  TaxBracket('300000', null, '0.28'),
];

TerritoryRules territoryRules(Territory territory) => switch (territory) {
      Territory.bizkaia => _bizkaia,
      Territory.gipuzkoa => _gipuzkoa,
      Territory.alava => _alava,
      Territory.navarra => _navarra,
      Territory.comun => _comun,
    };

const _nf13of2013 = Norm(NormKind.nf, '13/2013');
const _nf3of2014 = Norm(NormKind.nf, '3/2014');
const _nf33of2013 = Norm(NormKind.nf, '33/2013');
const _dfLeg4of2008 = Norm(NormKind.dfLeg, '4/2008');
const _ley35of2006 = Norm(NormKind.ley, '35/2006');

const _bizkaia = TerritoryRules(
  citations: TerritoryCitations(
    repurchase: [
      LegalReference([Article('43')], _nf13of2013)
    ],
    incomeCarryforward: [
      LegalReference([Article('66.1.a')], _nf13of2013)
    ],
    gainsCarryforward: [
      LegalReference([Article('66.1.b')], _nf13of2013)
    ],
  ),
  savingsScales: [
    SavingsBaseTaxScale(
      year: 2025,
      source: [
        LegalReference([Article('76')], _nf13of2013,
            wording: WordingBefore(Norm(NormKind.nf, '2/2025')),
            to: '2025-12-31')
      ],
      brackets: _basqueScaleUntil2025,
    ),
    SavingsBaseTaxScale(
      year: 2026,
      source: [
        LegalReference([Article('76')], _nf13of2013,
            wording: WordingBy(Norm(NormKind.nf, '2/2025')), from: '2026-01-01')
      ],
      brackets: _basqueScaleFrom2026,
    ),
  ],
  repurchase: [
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.listedSecurity,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: null,
      to: null,
      source: [
        LegalReference([Article('43.g')], _nf13of2013)
      ],
    ),
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.fungibleCrypto,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: '2025-01-01',
      to: null,
      source: [
        LegalReference([Article('43.i')], _nf13of2013,
            wording: WordingBy(Norm(NormKind.nf, '6/2025')),
            bulletin: Bulletin(BulletinName.bob, date: '2025-12-15'))
      ],
    ),
  ],
  swapValuation: [
    SwapValuationRule(
      source: [
        LegalReference(
            [Article('47.1.i'), Article('45.1'), Article('45.3')], _nf13of2013),
        LegalReference([Article('47.1.p')], _nf13of2013,
            wording: WordingBy(Norm(NormKind.nf, '6/2025')))
      ],
    ),
  ],
  lossCarryforwardYears: 4,
  // Art. 66.1 NF 13/2013 de Bizkaia: income and gains compensate only within
  // their own pool.
  crossOffsetLimit: '0',
  // Art. 9.24 over Art. 34.a and b. The exemption does not reach shares bought
  // in the two months before the payment when homogeneous ones are sold in the
  // two after; that is not applied.
  dividendExemption: DividendExemptionRule(
    limit: '1500',
    excludesCollectiveInvestment: true,
    source: [
      LegalReference([Article('9.24')], _nf13of2013)
    ],
  ),
  unlistedNotice: UnlistedNoticeRule(
    assetClass: RepurchaseAssetClass.fungibleCrypto,
    windowMonths: 12,
  ),
  acquisitionCoefficients: [
    AcquisitionCoefficientTable(
      saleYear: 2021,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '108/2020'),
            bulletin: Bulletin(BulletinName.bob, date: '2020-12-18'))
      ],
      coefficients: _basqueCoefficients2021,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2022,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '150/2021'),
            bulletin:
                Bulletin(BulletinName.bob, number: '236', date: '2021-12-10'))
      ],
      coefficients: _basqueCoefficients2022,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2023,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '141/2022'),
            bulletin:
                Bulletin(BulletinName.bob, number: '234', date: '2022-12-12'))
      ],
      coefficients: _basqueCoefficients2023,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2024,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '178/2023'),
            bulletin:
                Bulletin(BulletinName.bob, number: '232', date: '2023-12-04'))
      ],
      coefficients: _basqueCoefficients2024,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2025,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '125/2024'),
            bulletin:
                Bulletin(BulletinName.bob, number: '241', date: '2024-12-16'))
      ],
      coefficients: _basqueCoefficients2025,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2026,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '115/2025'),
            bulletin:
                Bulletin(BulletinName.bob, number: '239', date: '2025-12-15'))
      ],
      coefficients: _basqueCoefficients2026,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2027,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '102/2026'),
            bulletin:
                Bulletin(BulletinName.bob, number: '239', date: '2026-12-14'))
      ],
      coefficients: _basqueCoefficients2027,
    ),
  ],
);

const _gipuzkoa = TerritoryRules(
  citations: TerritoryCitations(
    repurchase: [
      LegalReference([Article('43')], _nf3of2014)
    ],
    incomeCarryforward: [
      LegalReference([Article('66')], _nf3of2014)
    ],
    gainsCarryforward: [
      LegalReference([Article('66')], _nf3of2014)
    ],
  ),
  savingsScales: [
    SavingsBaseTaxScale(
      year: 2025,
      source: [
        LegalReference([Article('76')], _nf3of2014,
            wording: WordingBefore(Norm(NormKind.nf, '1/2025')),
            to: '2025-12-31')
      ],
      brackets: _basqueScaleUntil2025,
    ),
    SavingsBaseTaxScale(
      year: 2026,
      source: [
        LegalReference([Article('76.1')], _nf3of2014,
            wording: WordingBy(Norm(NormKind.nf, '1/2025'), article: '13.Tres'),
            from: '2026-01-01')
      ],
      brackets: _basqueScaleFrom2026,
    ),
  ],
  repurchase: [
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.listedSecurity,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: null,
      to: null,
      source: [
        LegalReference([Article('43.g')], _nf3of2014)
      ],
    ),
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.fungibleCrypto,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: '2025-01-01',
      to: null,
      source: [
        LegalReference([Article('43.i')], _nf3of2014,
            wording: WordingBy(Norm(NormKind.nf, '2/2025')))
      ],
    ),
  ],
  swapValuation: [
    SwapValuationRule(source: [
      LegalReference([Article('47.1')], _nf3of2014),
      LegalReference([Article('47.1.e')], _nf3of2014, from: '2025-01-01')
    ]),
  ],
  lossCarryforwardYears: 4,
  crossOffsetLimit: '0',
  dividendExemption: DividendExemptionRule(
    limit: '1500',
    excludesCollectiveInvestment: true,
    source: [
      LegalReference([Article('9.24')], _nf3of2014)
    ],
  ),
  unlistedNotice: UnlistedNoticeRule(
    assetClass: RepurchaseAssetClass.fungibleCrypto,
    windowMonths: 12,
  ),
  acquisitionCoefficients: [
    AcquisitionCoefficientTable(
      saleYear: 2021,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '33/2020'),
            bulletin: Bulletin(BulletinName.bog, date: '2020-12-28'))
      ],
      coefficients: _basqueCoefficients2021,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2022,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '15/2021'),
            bulletin: Bulletin(BulletinName.bog, date: '2021-12-30'))
      ],
      coefficients: _basqueCoefficients2022,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2023,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '23/2022'),
            bulletin: Bulletin(BulletinName.bog, date: '2022-12-28'))
      ],
      coefficients: _basqueCoefficients2023,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2024,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '58/2023'),
            bulletin: Bulletin(BulletinName.bog, date: '2023-12-29'))
      ],
      coefficients: _basqueCoefficients2024,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2025,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '61/2024'),
            bulletin: Bulletin(BulletinName.bog, date: '2024-12-30'))
      ],
      coefficients: _basqueCoefficients2025,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2026,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '27/2025'),
            bulletin:
                Bulletin(BulletinName.bog, number: '249', date: '2025-12-30'))
      ],
      coefficients: _basqueCoefficients2026,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2027,
      source: [
        LegalReference([Additional('1')], Norm(NormKind.df, '27/2026'),
            bulletin:
                Bulletin(BulletinName.bog, number: '249', date: '2026-12-31'))
      ],
      coefficients: _basqueCoefficients2027,
    ),
  ],
);

const _alava = TerritoryRules(
  citations: TerritoryCitations(
    repurchase: [
      LegalReference([Article('43')], _nf33of2013)
    ],
    incomeCarryforward: [
      LegalReference([Article('66')], _nf33of2013)
    ],
    gainsCarryforward: [
      LegalReference([Article('66')], _nf33of2013)
    ],
  ),
  savingsScales: [
    SavingsBaseTaxScale(
      year: 2025,
      source: [
        LegalReference([Article('76')], _nf33of2013,
            wording: OriginalWording(),
            to: '2025-12-31',
            bulletin:
                Bulletin(BulletinName.botha, number: '140', date: '2013-12-09'))
      ],
      brackets: _basqueScaleUntil2025,
    ),
    SavingsBaseTaxScale(
      year: 2026,
      source: [
        LegalReference([Article('76.1')], _nf33of2013,
            wording:
                WordingBy(Norm(NormKind.nf, '3/2025'), article: '11.Cuatro'),
            from: '2026-01-01')
      ],
      brackets: _basqueScaleFrom2026,
    ),
  ],
  repurchase: [
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.listedSecurity,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: null,
      to: null,
      source: [
        LegalReference([Article('43.g')], _nf33of2013)
      ],
    ),
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.fungibleCrypto,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: '2025-01-01',
      to: null,
      source: [
        LegalReference([Article('43.i')], _nf33of2013,
            wording: WordingBy(Norm(NormKind.nf, '21/2025')))
      ],
    ),
  ],
  swapValuation: [
    SwapValuationRule(source: [
      LegalReference([Article('47.1.i')], _nf33of2013),
      LegalReference([Article('47.1.p')], _nf33of2013, from: '2025-01-01')
    ]),
  ],
  lossCarryforwardYears: 4,
  crossOffsetLimit: '0',
  dividendExemption: DividendExemptionRule(
    limit: '1500',
    excludesCollectiveInvestment: true,
    source: [
      LegalReference([Article('9.24')], _nf33of2013)
    ],
  ),
  unlistedNotice: UnlistedNoticeRule(
    assetClass: RepurchaseAssetClass.fungibleCrypto,
    windowMonths: 12,
  ),
  acquisitionCoefficients: [
    AcquisitionCoefficientTable(
      saleYear: 2021,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '1/2021'),
            bulletin:
                Bulletin(BulletinName.botha, number: '7', date: '2021-01-20'))
      ],
      coefficients: _basqueCoefficients2021,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2022,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '3/2022'),
            bulletin:
                Bulletin(BulletinName.botha, number: '8', date: '2022-01-19'))
      ],
      coefficients: _basqueCoefficients2022,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2023,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '1/2023'),
            bulletin:
                Bulletin(BulletinName.botha, number: '10', date: '2023-01-25'))
      ],
      coefficients: _basqueCoefficients2023,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2024,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '51/2023'),
            bulletin:
                Bulletin(BulletinName.botha, number: '150', date: '2023-12-29'))
      ],
      coefficients: _basqueCoefficients2024,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2025,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '27/2024'),
            bulletin: Bulletin(BulletinName.botha, date: '2024-12-30'))
      ],
      coefficients: _basqueCoefficients2025,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2026,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '41/2025'),
            bulletin:
                Bulletin(BulletinName.botha, number: '146', date: '2025-12-26'))
      ],
      coefficients: _basqueCoefficients2026,
    ),
    AcquisitionCoefficientTable(
      saleYear: 2027,
      source: [
        LegalReference([Article('1')], Norm(NormKind.df, '51/2026'),
            bulletin:
                Bulletin(BulletinName.botha, number: '151', date: '2026-12-30'))
      ],
      coefficients: _basqueCoefficients2027,
    ),
  ],
);

const _navarra = TerritoryRules(
  citations: TerritoryCitations(
    repurchase: [
      LegalReference([Article('39.6')], _dfLeg4of2008)
    ],
    incomeCarryforward: [
      LegalReference([Article('54.2'), Article('54.3')], _dfLeg4of2008)
    ],
    gainsCarryforward: [
      LegalReference([Article('54.2'), Article('54.3')], _dfLeg4of2008)
    ],
  ),
  savingsScales: [
    SavingsBaseTaxScale(
      year: 2025,
      source: [
        LegalReference([Article('60')], _dfLeg4of2008,
            wording: WordingBy(Norm(NormKind.lf, '36/2022')))
      ],
      brackets: [
        TaxBracket('0', '6000', '0.20'),
        TaxBracket('6000', '10000', '0.22'),
        TaxBracket('10000', '15000', '0.24'),
        TaxBracket('15000', '200000', '0.26'),
        TaxBracket('200000', '300000', '0.27'),
        TaxBracket('300000', null, '0.28'),
      ],
    ),
  ],
  // Art. 39.6.f: two months for listed securities. Letter g gives one year to
  // those not listed, which the app cannot tell apart, as in común. The rule
  // speaks only of securities: a crypto loss computes whole.
  repurchase: [
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.listedSecurity,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: null,
      to: null,
      source: [
        LegalReference([Article('39.6.f')], _dfLeg4of2008)
      ],
    ),
  ],
  swapValuation: [
    SwapValuationRule(source: [
      LegalReference([Article('43.1.h')], _dfLeg4of2008)
    ]),
  ],
  lossCarryforwardYears: 4,
  crossOffsetLimit: '0.25',
  dividendExemption: null,
  unlistedNotice: UnlistedNoticeRule(
    assetClass: RepurchaseAssetClass.fungibleCrypto,
    windowMonths: 12,
  ),
  acquisitionCoefficients: [],
);

const _comun = TerritoryRules(
  citations: TerritoryCitations(
    repurchase: [
      LegalReference([Article('33.5')], _ley35of2006)
    ],
    incomeCarryforward: [
      LegalReference([Article('49.1.a')], _ley35of2006)
    ],
    gainsCarryforward: [
      LegalReference([Article('49.1.b')], _ley35of2006)
    ],
  ),
  // Arts. 66.1 (state) and 76 (regional) LIRPF add up to one scale, the same
  // in every autonomous community. Ley 7/2024 added the 30% bracket from 2025;
  // no earlier scale is on file.
  savingsScales: [
    SavingsBaseTaxScale(
      year: 2025,
      source: [
        LegalReference([Article('66.1'), Article('76')], _ley35of2006,
            wording: WordingBy(Norm(NormKind.ley, '7/2024')),
            from: '2025-01-01')
      ],
      brackets: [
        TaxBracket('0', '6000', '0.19'),
        TaxBracket('6000', '50000', '0.21'),
        TaxBracket('50000', '200000', '0.23'),
        TaxBracket('200000', '300000', '0.27'),
        TaxBracket('300000', null, '0.30'),
      ],
    ),
  ],
  // Art. 33.5.f: two months for securities admitted to trading on a regulated
  // EEA market or an equivalent one (the US included, DGT V0778-25). Letter g
  // gives one year to those not admitted; the app does not know the market a
  // security trades on, so stocks and ETFs take letter f. Crypto has no
  // repurchase rule.
  repurchase: [
    RepurchaseRule(
      assetClass: RepurchaseAssetClass.listedSecurity,
      windowMonths: 2,
      acquisitions: RepurchaseAcquisitions.all,
      from: null,
      to: null,
      source: [
        LegalReference([Article('33.5.f')], _ley35of2006)
      ],
    ),
  ],
  // Art. 37.1.h LIRPF: a swap is valued at the greater of the two.
  swapValuation: [
    SwapValuationRule(source: [
      LegalReference([Article('37.1.h')], _ley35of2006),
      LegalReference([], Norm(NormKind.dgt, 'V0999-18'))
    ]),
  ],
  lossCarryforwardYears: 4,
  // Art. 49.1.a and b LIRPF: up to 25% of the other pool's positive balance.
  crossOffsetLimit: '0.25',
  dividendExemption: null,
  // Whether art. 33.5.e reaches crypto rebought within a year is unsettled by
  // the DGT.
  unlistedNotice: UnlistedNoticeRule(
    assetClass: RepurchaseAssetClass.fungibleCrypto,
    windowMonths: 12,
  ),
  acquisitionCoefficients: [],
);
