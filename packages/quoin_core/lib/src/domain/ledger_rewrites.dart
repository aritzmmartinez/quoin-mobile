import 'package:quoin_core/src/decimal/dec.dart';
import 'package:quoin_core/src/domain/ledger.dart';

typedef RewritableRow = Map<String, Object?>;
typedef LedgerPatch = Map<String, String>;

const krakenSource = 'KRAKEN_CSV';

final class LedgerRewrite {
  const LedgerRewrite({
    required this.field,
    required this.from,
    required this.to,
    this.types,
    this.sources,
  });

  final String field;
  final Set<String>? types;
  final Set<String>? sources;
  final bool Function(String value) from;
  final bool Function(String value) to;
}

bool _isZero(String value) => Dec.tryParse(value)?.isZero ?? false;

bool _isPositive(String value) => Dec.tryParse(value)?.isPositive ?? false;

final ledgerRewrites = <LedgerRewrite>[
  LedgerRewrite(
    field: 'funding',
    from: (value) => value == 'CASH',
    to: (value) => value == 'IN_KIND',
  ),
  const LedgerRewrite(
    field: 'taxWithheld',
    types: {'INTEREST'},
    sources: {tradeRepublicSource},
    from: _isZero,
    to: _isPositive,
  ),
];

const _defaults = {'funding': 'CASH', 'taxWithheld': '0'};

String _valueOf(RewritableRow row, String field) =>
    row[field] as String? ?? _defaults[field]!;

LedgerRewrite? _ruleFor(String field, RewritableRow row) {
  for (final rule in ledgerRewrites) {
    if (rule.field == field &&
        (rule.types?.contains(row['type']) ?? true) &&
        (rule.sources?.contains(row['source']) ?? true)) {
      return rule;
    }
  }
  return null;
}

enum JoinDirection { adopt, keep }

JoinDirection? joinDirection(
  String field,
  RewritableRow stored,
  RewritableRow incoming,
) {
  if (stored['type'] != incoming['type'] ||
      stored['source'] != incoming['source']) {
    return null;
  }
  final rule = _ruleFor(field, stored);
  if (rule == null) return null;
  final mine = _valueOf(stored, field);
  final theirs = _valueOf(incoming, field);
  if (rule.from(mine) && rule.to(theirs)) return JoinDirection.adopt;
  if (rule.to(mine) && rule.from(theirs)) return JoinDirection.keep;
  return null;
}

sealed class Reconciled {
  const Reconciled();

  Map<String, Object?> toJson();
}

final class Join extends Reconciled {
  const Join(this.patch);

  final LedgerPatch patch;

  @override
  Map<String, Object?> toJson() => {'kind': 'join', 'patch': patch};
}

final class SetAsideFields extends Reconciled {
  const SetAsideFields(this.fields);

  final List<String> fields;

  @override
  Map<String, Object?> toJson() => {'kind': 'set-aside', 'fields': fields};
}

Reconciled reconcileLedgerRows(
  RewritableRow stored,
  RewritableRow incoming,
  Iterable<String> fields,
) {
  final patch = <String, String>{};
  final unruled = <String>[];
  Object? read(RewritableRow row, String field) =>
      _defaults.containsKey(field) ? _valueOf(row, field) : row[field];
  for (final field in fields) {
    if (read(stored, field) == read(incoming, field)) continue;
    switch (joinDirection(field, stored, incoming)) {
      case null:
        unruled.add(field);
      case JoinDirection.adopt:
        patch[field] = _valueOf(incoming, field);
      case JoinDirection.keep:
        break;
    }
  }
  return unruled.isNotEmpty ? SetAsideFields(unruled) : Join(patch);
}

LedgerPatch importRewrite(RewritableRow stored, RewritableRow incoming) => {
      for (final LedgerRewrite(:field) in ledgerRewrites)
        if (joinDirection(field, stored, incoming) == JoinDirection.adopt)
          field: _valueOf(incoming, field),
    };

const _krakenIncomeSuffix = ':income';

String operationKeyOf(RewritableRow row) {
  final source = row['source']! as String;
  if (row['linkId'] case final String linkId) return '$source::$linkId';
  final id = row['externalId'] as String? ?? '';
  final base = source == krakenSource && id.endsWith(_krakenIncomeSuffix)
      ? id.substring(0, id.length - _krakenIncomeSuffix.length)
      : id;
  return '$source::$base';
}
