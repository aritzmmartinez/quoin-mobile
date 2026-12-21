import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/app/router.dart';
import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_tokens.dart';
import 'package:quoin/src/core/theme/quoin_type.dart';
import 'package:quoin/src/features/portfolio/presentation/widgets/sample_actions.dart';
import 'package:quoin/src/features/sync/domain/entities/effect_outcome.dart';
import 'package:quoin/src/features/sync/domain/entities/sync_outcome.dart';
import 'package:quoin/src/features/sync/domain/usecases/sync_now.dart';
import 'package:quoin/src/features/sync/presentation/providers/sync_providers.dart';
import 'package:quoin/src/features/sync/presentation/widgets/conflict_card.dart';
import 'package:quoin/src/features/sync/presentation/widgets/set_aside_card.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_detail_view.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_failure_text.dart';
import 'package:quoin/src/ui/atoms/quoin_icon.dart';
import 'package:quoin/src/ui/atoms/quoin_card.dart';
import 'package:quoin/src/ui/molecules/empty_state.dart';
import 'package:quoin/src/ui/templates/quoin_page.dart';
import 'package:quoin/src/ui/atoms/quoin_section_label.dart';

class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  Result<SyncPass>? _result;
  final Map<String, Map<String, Resolution>> _choices = {};
  final Set<String> _confirmed = {};
  var _waitingAtMost = 0;
  var _searched = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_run);
  }

  Future<void> _run() async {
    setState(() => _result = null);
    if (await holdsSample(ref)) {
      if (mounted) setState(() => _result = const Err(SampleDataFailure()));
      return;
    }
    if (!mounted) return;
    final result = await ref
        .read(syncControllerProvider.notifier)
        .sync(
          resolutions: {
            for (final MapEntry(:key, :value) in _choices.entries)
              if (value.isNotEmpty) key: Map.of(value),
          },
          confirm: Set.of(_confirmed),
          search: _searched ? PcSearch.held : PcSearch.always,
        );
    _searched = true;
    if (!mounted) return;
    setState(() {
      _result = result;
      if (result case Ok(value: final pass)) {
        final waiting = pass.waiting.length;
        if (waiting > _waitingAtMost) _waitingAtMost = waiting;
        pruneChoices(_choices, pass);
      }
    });
  }

  Future<void> _clearSample() async {
    if (await clearSample(context, ref) && mounted) await _run();
  }

  Future<void> _answer(
    String sha256,
    SyncSameIdentity question, {
    required bool samePc,
  }) async {
    setState(() => _result = null);
    final answered = await ref
        .read(pcIdentityProvider)
        .resolve(sha256, question, samePc: samePc);
    if (!mounted) return;
    if (answered case Err(:final failure)) {
      return setState(() => _result = Err(failure));
    }
    await _run();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = l10n.settingsSync;
    return switch (_result) {
      null => QuoinPage(
        title: title,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: QuoinSpace.card,
            children: [
              const CircularProgressIndicator(),
              Text(
                switch (_names(ref.watch(syncControllerProvider).searching)) {
                  '' => l10n.syncRunning(_names(null)),
                  final lost => l10n.syncSearchingPc(lost),
                },
                textAlign: TextAlign.center,
                style: QuoinType.of(context).row,
              ),
            ],
          ),
        ),
      ),
      Err(:final failure) => _failed(context, failure),
      Ok(value: final pass) when pass.noneAnswered => _failed(
        context,
        pass.unanswered,
      ),
      Ok(value: final pass) => switch (pass.waiting) {
        [final pc, ...] => QuoinPage.list(
          title: title,
          children: [
            if (_waitingAtMost > 1)
              QuoinSectionLabel(
                l10n.syncPcStep(
                  pc.pairing.pcName,
                  '${_waitingAtMost - pass.waiting.length + 1}',
                  '$_waitingAtMost',
                ),
              )
            // The first sync names its PC in its own title.
            else if (pc.result case Ok(value: SyncPreview()))
              const SizedBox(height: QuoinSpace.s)
            else
              QuoinSectionLabel.heading(pc.pairing.pcName),
            ..._waiting(context, pc),
          ],
        ),
        [] => QuoinPage.list(
          title: '',
          actions: [
            FilledButton.icon(
              onPressed: _run,
              icon: const QuoinIcon(QuoinIcons.sync),
              label: Text(l10n.syncNow),
            ),
            OutlinedButton(
              onPressed: () => context.push(Routes.pair),
              child: Text(l10n.syncWithAnother),
            ),
          ],
          children: _done(context, pass),
        ),
      },
    };
  }

  /// The names of the PCs of [only], or of every PC that syncs.
  String _names(Set<String>? only) =>
      switch (ref.read(pairingsProvider).value) {
        Ok(:final value) => [
          for (final pc in value.pcs)
            if (only?.contains(pc.sha256) ?? !pc.shared) pc.pcName,
        ].join(', '),
        _ => '',
      };

  Widget _failed(BuildContext context, Failure failure) {
    final l10n = AppLocalizations.of(context);
    return QuoinPage(
      title: l10n.settingsSync,
      body: EmptyState(
        icon: QuoinIcons.alert,
        title: l10n.syncFailedTitle,
        body: syncFailureDetail(l10n, failure),
        negative: true,
        actionLabel: switch (failure) {
          PcUnreachableFailure() ||
          PcNotFoundOnNetworkFailure() => l10n.syncRescan,
          NotPairedFailure() => l10n.syncPair,
          SampleDataFailure() => l10n.sampleClearFull,
          _ => l10n.syncNow,
        },
        onAction: switch (failure) {
          PcUnreachableFailure() ||
          PcNotFoundOnNetworkFailure() ||
          NotPairedFailure() => () => context.pushReplacement(Routes.pair),
          SampleDataFailure() => _clearSample,
          _ => _run,
        },
      ),
    );
  }

  List<Widget> _waiting(BuildContext context, PcSync pc) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final sha = pc.pairing.sha256;
    return switch (pc.result) {
      Ok(value: SyncPreview(:final toPhone, :final toPc)) => [
        Semantics(
          header: true,
          child: Text(
            l10n.syncFirstTitle(pc.pairing.pcName),
            style: type.heading,
          ),
        ),
        const SizedBox(height: QuoinSpace.s),
        Text(
          l10n.syncFirstIntro,
          style: type.secondary.copyWith(color: QuoinColors.of(context).body),
        ),
        SyncDetailView(detail: toPhone, direction: SyncDirection.toPhone),
        SyncDetailView(
          detail: toPc,
          direction: SyncDirection.toPc,
          setAside: false,
        ),
        const SizedBox(height: QuoinSpace.gutter),
        FilledButton(
          onPressed: () {
            _confirmed.add(sha);
            _run();
          },
          child: Text(l10n.syncConfirm),
        ),
      ],
      Ok(
        value: SyncConflicts(
          :final conflicts,
          :final setAside,
          :final instrumentNames,
          :final operations,
        ),
      ) =>
        [
          Text(l10n.syncConflictsIntro, style: type.row),
          for (final conflict in conflicts) ...[
            const SizedBox(height: QuoinSpace.m),
            ConflictCard(
              conflict: conflict,
              names: instrumentNames,
              choice: _choices[sha]?[conflictKey(conflict)],
              onChanged: (choice) => setState(
                () => (_choices[sha] ??= {})[conflictKey(conflict)] = choice,
              ),
            ),
          ],
          if (operations.isEmpty)
            SetAsideView(rows: setAside)
          else
            ..._setAsideChoices(context, pc, operations),
          const SizedBox(height: QuoinSpace.gutter),
          FilledButton(
            onPressed:
                conflicts.every(
                  (c) => _choices[sha]?.containsKey(conflictKey(c)) ?? false,
                )
                ? _run
                : null,
            child: Text(l10n.syncApply),
          ),
        ],
      Ok(value: final SyncSameIdentity question) => [
        Text(
          l10n.syncSameIdentityTitle(pc.pairing.pcName, question.other.pcName),
          style: type.row,
        ),
        const SizedBox(height: QuoinSpace.m),
        Text(l10n.syncSameIdentityQuestion, style: type.row),
        const SizedBox(height: QuoinSpace.gutter),
        FilledButton(
          onPressed: () => _answer(sha, question, samePc: true),
          child: Text(l10n.syncSamePc),
        ),
        const SizedBox(height: QuoinSpace.s),
        OutlinedButton(
          onPressed: () => _answer(sha, question, samePc: false),
          child: Text(l10n.syncOtherPc),
        ),
      ],
      _ => const [],
    };
  }

  List<Widget> _done(BuildContext context, SyncPass pass) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final status = ref.watch(syncControllerProvider);
    final followUp = status.finishing ? null : status.followUp;
    final prices = followUp?.prices;
    final rates = {
      for (final outcome in followUp?.effects ?? const <EffectOutcome>[])
        if (outcome case EffectFailed(effect: RatesEffect(:final currency)))
          currency,
      if (prices case Ok(:final value)) ...value.unavailableRates,
    }.toList()..sort();
    return [
      if (pass.pcs.any((pc) => pc.done))
        _DoneHeader(
          title: l10n.syncAllDone(
            [
              for (final pc in pass.pcs)
                if (pc.done) pc.pairing.pcName,
            ].join(', '),
          ),
        ),
      if (status.finishing) _Notice(text: l10n.syncPricesRunning),
      if (prices case Ok(value: PricesOutcome(pending: [_, ...])))
        _Notice(text: l10n.syncPricesPending),
      if (prices case Err()) _Notice(text: l10n.syncPricesFailed),
      if (rates.isNotEmpty)
        _Notice(text: l10n.syncRatesUnavailable(rates.join(', '))),
      for (final pc in pass.pcs) ...[
        QuoinSectionLabel.heading(pc.pairing.pcName),
        ...switch (pc.result) {
          Ok(value: SyncDone(:final toPhone, :final toPc, :final operations)) =>
            [
              ...syncDetailSections(
                context,
                toPhone: toPhone,
                toPc: toPc,
                setAside: operations.isEmpty,
              ),
              if (operations.isNotEmpty) ...[
                ..._setAsideChoices(context, pc, operations),
                const SizedBox(height: QuoinSpace.gutter),
                FilledButton(
                  onPressed:
                      operations.any(
                        (o) =>
                            _choices[pc.pairing.sha256]?.containsKey(
                              o.resolutionKey,
                            ) ??
                            false,
                      )
                      ? _run
                      : null,
                  child: Text(l10n.syncResolve),
                ),
              ],
            ],
          Err(:final failure) => [
            QuoinCard(
              child: Text(syncFailureDetail(l10n, failure), style: type.row),
            ),
          ],
          Ok() => const <Widget>[],
        },
      ],
    ];
  }

  List<Widget> _setAsideChoices(
    BuildContext context,
    PcSync pc,
    List<SetAsideOperation> operations,
  ) {
    final l10n = AppLocalizations.of(context);
    final type = QuoinType.of(context);
    final sha = pc.pairing.sha256;
    return [
      const SizedBox(height: QuoinSpace.section),
      Semantics(
        header: true,
        child: Text(l10n.syncSetAsideTitle, style: type.rowStrong),
      ),
      const SizedBox(height: QuoinSpace.xs),
      Text(
        l10n.syncSetAsideChoose,
        style: type.secondary.copyWith(color: QuoinColors.of(context).muted),
      ),
      for (final operation in operations) ...[
        const SizedBox(height: QuoinSpace.m),
        SetAsideCard(
          operation: operation,
          pcName: pc.pairing.pcName,
          choice: _choices[sha]?[operation.resolutionKey],
          onChanged: (choice) => setState(
            () => (_choices[sha] ??= {})[operation.resolutionKey] = choice,
          ),
        ),
      ],
    ];
  }
}

void pruneChoices(Map<String, Map<String, Resolution>> choices, SyncPass pass) {
  for (final pc in pass.pcs) {
    final open = switch (pc.result) {
      Ok(value: SyncConflicts(:final conflicts, :final operations)) => {
        for (final c in conflicts) conflictKey(c),
        for (final o in operations) o.resolutionKey,
      },
      Ok(value: SyncDone(:final operations)) => {
        for (final o in operations) o.resolutionKey,
      },
      _ => const <String>{},
    };
    choices[pc.pairing.sha256]?.removeWhere((key, _) => !open.contains(key));
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: QuoinSpace.m),
    child: QuoinCard(child: Text(text, style: QuoinType.of(context).row)),
  );
}

class _DoneHeader extends StatelessWidget {
  const _DoneHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: QuoinSpace.s, bottom: QuoinSpace.s),
      child: Column(
        spacing: QuoinSpace.m,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              shape: CircleBorder(side: BorderSide(color: c.border)),
            ),
            child: SizedBox.square(
              dimension: 72,
              child: Center(
                child: QuoinIcon(
                  QuoinIcons.check,
                  size: QuoinIconSize.large,
                  color: c.positive,
                ),
              ),
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: QuoinType.of(context).heading,
            ),
          ),
        ],
      ),
    );
  }
}
