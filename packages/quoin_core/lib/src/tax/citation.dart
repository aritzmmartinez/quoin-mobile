import '../domain/coded.dart';

/// Official abbreviations: they are names, and no language translates them.
enum NormKind with Coded {
  nf('NF'),
  df('DF'),
  dfLeg('DFLeg'),
  lf('LF'),
  ley('Ley'),
  dgt('DGT');

  const NormKind(this.code);

  @override
  final String code;
}

final class Norm {
  const Norm(this.kind, this.number);

  final NormKind kind;
  final String number;

  @override
  bool operator ==(Object other) =>
      other is Norm && other.kind == kind && other.number == number;

  @override
  int get hashCode => Object.hash(kind, number);
}

sealed class Provision {
  const Provision(this.number);

  final String number;
}

final class Article extends Provision {
  const Article(super.number);
}

/// A disposición adicional.
final class Additional extends Provision {
  const Additional(super.number);
}

/// Which text of the provision is meant.
sealed class Wording {
  const Wording();
}

/// The one the norm was passed with.
final class OriginalWording extends Wording {
  const OriginalWording();
}

/// The one in force before [norm] changed it.
final class WordingBefore extends Wording {
  const WordingBefore(this.norm);

  final Norm norm;
}

/// The one [norm] gave it, in its [article].
final class WordingBy extends Wording {
  const WordingBy(this.norm, {this.article});

  final Norm norm;
  final String? article;
}

enum BulletinName with Coded {
  bob('BOB'),
  bog('BOG'),
  botha('BOTHA');

  const BulletinName(this.code);

  @override
  final String code;
}

/// Where the cited text was published.
final class Bulletin {
  const Bulletin(this.name, {this.number, required this.date});

  final BulletinName name;
  final String? number;
  final String date;
}

/// [from] and [to] are the calendar days the text is in force, inclusive.
final class LegalReference {
  const LegalReference(
    this.provisions,
    this.norm, {
    this.wording,
    this.from,
    this.to,
    this.bulletin,
  });

  /// Empty for a ruling cited whole.
  final List<Provision> provisions;
  final Norm norm;
  final Wording? wording;
  final String? from;
  final String? to;
  final Bulletin? bulletin;
}

/// What a rule rests on, as data: the core writes no words, so a language is
/// added without touching it. It does not name the territory either; the
/// screen that needs it does.
typedef Citation = List<LegalReference>;
