import 'dart:convert';
import 'dart:io';

import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

typedef Json = Map<String, Object?>;

void main() {
  final contract =
      jsonDecode(File('test/contract/fx-schedule.json').readAsStringSync())
          as Json;

  group('fx schedule contract', () {
    for (final c in (contract['cases']! as List<Object?>).cast<Json>()) {
      final expected = c['expect']! as Json;
      test(c['name']! as String, () {
        switch (c['kind']) {
          case 'latest':
            expect(
              latestEcbDay(DateTime.parse(c['now']! as String)),
              expected['day'],
            );
          case 'fetch-from':
            final stored = c['stored']! as Json;
            expect(
              ecbFetchFrom(
                needed: c['needed']! as String,
                firstUse: c['firstUse'] as String?,
                stored: (
                  first: stored['first'] as String?,
                  last: stored['last'] as String?,
                ),
                now: DateTime.parse(c['now']! as String),
              ),
              expected['from'],
            );
          case 'hold':
            final hold = EcbHold();
            final holds = <String>[];
            for (final step in (c['steps']! as List<Object?>).cast<Json>()) {
              final at = DateTime.parse(step['at']! as String);
              final currency = step['currency']! as String;
              if (step['kind'] == 'answered') {
                hold.answered(currency, step['newest'] as String?, at);
              } else {
                holds.add(hold.holds(currency, at) ? 'held' : 'free');
              }
            }
            expect(holds, expected['holds']);
          default:
            throw StateError('Unknown kind ${c['kind']}');
        }
      });
    }
  });
}
