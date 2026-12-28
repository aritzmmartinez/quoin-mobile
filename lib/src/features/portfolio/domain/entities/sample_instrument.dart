enum SampleInstrument {
  fund('IE00QSAMPLE1'),
  bonds('IE00QSAMPLE2'),
  gold('XS00QSAMPLE3'),
  tech('US00QSAMPLE4'),
  coin('QSAMPLECOIN'),
  token('QSAMPLETOKEN'),
  emerging('IE00QSAMPLE7'),
  property('IE00QSAMPLE8'),
  health('IE00QSAMPLE9'),
  industrial('ES00QSAMPLE10'),
  cryptoEtp('GB00QSAMPLE11');

  const SampleInstrument(this.id);

  final String id;
}

typedef SampleNames = String Function(SampleInstrument instrument);
