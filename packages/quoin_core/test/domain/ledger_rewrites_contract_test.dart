import 'dart:convert';
import 'dart:io';

import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

typedef Json = Map<String, Object?>;

Object? plain(Object? value) => jsonDecode(jsonEncode(value));

void main() {
  final contract =
      jsonDecode(File('test/contract/ledger-rewrites.json').readAsStringSync())
          as Json;

  group('ledger rewrites contract', () {
    for (final c in (contract['cases']! as List<Object?>).cast<Json>()) {
      test(c['name']! as String, () {
        final Object? actual;
        switch (c['kind']) {
          case 'merge':
            final stored = c['stored']! as Json;
            final incoming = c['incoming']! as Json;
            final fields = {...stored.keys, ...incoming.keys}
                .where((f) => f != 'source' && f != 'externalId');
            actual = reconcileLedgerRows(stored, incoming, fields).toJson();
          case 'import':
            actual =
                importRewrite(c['stored']! as Json, c['incoming']! as Json);
          case 'operation':
            actual = {
              'keys': [
                for (final row in (c['rows']! as List<Object?>).cast<Json>())
                  operationKeyOf(row),
              ],
            };
          default:
            throw StateError('Unknown kind ${c['kind']}');
        }
        expect(plain(actual), plain(c['expect']));
      });
    }
  });
}
