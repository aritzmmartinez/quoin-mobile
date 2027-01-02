import 'package:quoin_core/quoin_core.dart';

import 'ledger_rows.dart';

Json _norm(Norm n) => {'kind': n.kind.code, 'number': n.number};

List<Json>? citationJson(Citation? citation) => citation == null
    ? null
    : [
        for (final ref in citation)
          {
            'provisions': [
              for (final p in ref.provisions)
                {
                  'kind': switch (p) {
                    Article() => 'article',
                    Additional() => 'additional',
                  },
                  'number': p.number,
                },
            ],
            'norm': _norm(ref.norm),
            'wording': switch (ref.wording) {
              null => null,
              OriginalWording() => {'kind': 'original'},
              WordingBefore(:final norm) => {
                  'kind': 'before',
                  'norm': _norm(norm),
                },
              WordingBy(:final norm, :final article) => {
                  'kind': 'by',
                  'norm': _norm(norm),
                  'article': article,
                },
            },
            'from': ref.from,
            'to': ref.to,
            'bulletin': switch (ref.bulletin) {
              null => null,
              Bulletin(:final name, :final number, :final date) => {
                  'name': name.code,
                  'number': number,
                  'date': date,
                },
            },
          },
      ];

String brief(Citation citation) => [
      for (final ref in citation)
        [
          if (ref.provisions.isNotEmpty)
            [
              for (final p in ref.provisions)
                p is Additional ? 'DA ${p.number}' : p.number,
            ].join(','),
          '${ref.norm.kind.code} ${ref.norm.number}',
          ...switch (ref.wording) {
            null => const <String>[],
            OriginalWording() => ['original'],
            WordingBefore(:final norm) => [
                'before ${norm.kind.code} ${norm.number}',
              ],
            WordingBy(:final norm, :final article) => [
                'by ${norm.kind.code} ${norm.number}',
                if (article != null) article,
              ],
          },
          if (ref.from case final from?) 'from $from',
          if (ref.to case final to?) 'to $to',
          if (ref.bulletin
              case Bulletin(
                :final name,
                :final number,
                :final date,
              ))
            [name.code, if (number != null) number, date].join(' '),
        ].join(' '),
    ].join('; ');
