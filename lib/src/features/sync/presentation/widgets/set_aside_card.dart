import 'package:flutter/material.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/l10n/quoin_format.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_detail_view.dart';
import 'package:quoin/src/ui/atoms/quoin_card.dart';
import 'package:quoin/src/ui/molecules/quoin_segmented.dart';

class SetAsideCard extends StatelessWidget {
  const SetAsideCard({
    super.key,
    required this.operation,
    required this.pcName,
    required this.choice,
    required this.onChanged,
  });

  final SetAsideOperation operation;
  final String pcName;
  final Resolution? choice;
  final ValueChanged<Resolution> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final c = QuoinColors.of(context);
    final first = operation.rows.first.local;
    return QuoinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: QuoinSpace.s,
        children: [
          Text(
            operation.instrument ?? ledgerTypeLabel(l10n, first.type),
            style: type.rowStrong,
          ),
          _Sides(
            phone: l10n.syncVersionPhone,
            pc: pcName,
            style: type.secondary.copyWith(color: c.muted),
          ),
          for (final (i, version) in operation.rows.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.borderSubtle),
            for (final field in _shown(version))
              _FieldRow(
                label: _capitalized(ledgerColumnLabel(l10n, field)),
                phone: _value(context, version.local, field),
                pc: _value(context, version.incoming, field),
                differs: version.fields.contains(field),
                figure: _figures.contains(field),
              ),
          ],
          const SizedBox(height: QuoinSpace.xs),
          QuoinSegmented<Resolution?>(
            segments: [
              (Resolution.keep, l10n.syncKeepPhoneVersion),
              (Resolution.take, l10n.syncTakePcVersion(pcName)),
            ],
            selected: choice,
            onChanged: (value) => onChanged(value!),
          ),
        ],
      ),
    );
  }

  static const _figures = {
    'quantity',
    'price',
    'grossAmount',
    'fees',
    'taxWithheld',
    'originalAmount',
    'fxRate',
  };

  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  static List<String> _shown(SetAsideVersion version) {
    final l = version.local.toJson();
    final r = version.incoming.toJson();
    bool any(String field) =>
        l[field] != null || r[field] != null || version.fields.contains(field);
    bool nonZero(String field) =>
        l[field] != '0' || r[field] != '0' || version.fields.contains(field);
    final shown = [
      'ts',
      'type',
      if (any('quantity')) 'quantity',
      if (any('price')) 'price',
      'grossAmount',
      if (nonZero('fees')) 'fees',
      if (nonZero('taxWithheld')) 'taxWithheld',
    ];
    bool repeats(Map<String, Object?> row) =>
        row['originalAmount'] == row['grossAmount'] &&
        row['originalCurrency'] == row['currency'];
    final converted = !repeats(l) || !repeats(r);
    return [
      ...shown,
      for (final field in version.fields)
        if (!shown.contains(field))
          if (converted ||
              (field != 'originalAmount' && field != 'originalCurrency'))
            field,
    ];
  }

  static String _value(BuildContext context, LedgerRecord row, String field) {
    final l10n = AppLocalizations.of(context);
    final format = QuoinFormat.of(context);
    final json = row.toJson();
    String amount(String? text, [String? currency]) {
      final value = text == null ? null : Dec.tryParse(text);
      if (value == null) return text ?? l10n.syncEmptyValue;
      final unit = currency ?? row.currency;
      return unit == 'EUR'
          ? format.money(Money.of(value))
          : '${format.quantity(value)} $unit';
    }

    return switch (field) {
      'ts' => instantDay(context, row.ts),
      'type' => l10n.movementType(
        row.funding == 'IN_KIND' ? '${row.type}_IN_KIND' : row.type,
      ),
      'quantity' => switch (row.quantity) {
        final text? when Dec.tryParse(text) != null => format.quantity(
          Dec.parse(text),
        ),
        final text => text ?? l10n.syncEmptyValue,
      },
      'price' => switch (row.price) {
        final text? when Money.tryParse(text) != null =>
          row.currency == 'EUR'
              ? format.price(Money.parse(text))
              : '${format.plain.quantity(Dec.parse(text))} ${row.currency}',
        final text => text ?? l10n.syncEmptyValue,
      },
      'originalAmount' => amount(row.originalAmount, row.originalCurrency),
      'grossAmount' ||
      'fees' ||
      'taxWithheld' => amount(json[field] as String?),
      _ => switch (json[field]) {
        null || '' => l10n.syncEmptyValue,
        final value => '$value',
      },
    };
  }
}

class _Sides extends StatelessWidget {
  const _Sides({required this.phone, required this.pc, required this.style});

  final String phone;
  final String pc;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      spacing: QuoinSpace.s,
      children: [
        const Spacer(),
        Expanded(flex: 2, child: Text(phone, style: style)),
        Expanded(flex: 2, child: Text(pc, style: style)),
      ],
    ),
  );
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.phone,
    required this.pc,
    required this.differs,
    required this.figure,
  });

  final String label;
  final String phone;
  final String pc;
  final bool differs;
  final bool figure;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final c = QuoinColors.of(context);
    final role = figure ? type.secondary.mono : type.secondary;
    final value = differs
        ? role.copyWith(color: c.accent, fontWeight: FontWeight.w600)
        : role.copyWith(color: c.body);
    return MergeSemantics(
      child: Semantics(
        label: differs ? l10n.syncFieldDiffers : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: QuoinSpace.s,
          children: [
            Expanded(
              child: Text(
                label,
                style: type.secondary.copyWith(
                  color: differs ? c.accent : c.muted,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                phone,
                style: value,
                semanticsLabel: spoken(context, phone),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                pc,
                style: value,
                semanticsLabel: spoken(context, pc),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
