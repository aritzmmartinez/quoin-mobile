import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/core/error/result.dart';
import 'package:quoin/src/features/settings/presentation/providers/settings_providers.dart';
import 'package:quoin/src/features/sync/domain/entities/sync_outcome.dart';
import 'package:quoin/src/core/error/failures.dart';
import 'package:quoin/src/core/l10n/gen/app_localizations.dart';
import 'package:quoin/src/features/portfolio/presentation/providers/portfolio_providers.dart';
import 'package:quoin/src/features/sync/domain/entities/pairing.dart';
import 'package:quoin/src/features/sync/domain/usecases/finish_sync.dart';
import 'package:quoin/src/features/sync/domain/usecases/sync_now.dart';
import 'package:quoin/src/features/sync/presentation/providers/sync_providers.dart';
import 'package:quoin/src/features/sync/presentation/widgets/sync_actions.dart';
import 'package:quoin/src/features/settings/domain/entities/preferences.dart';
import 'package:quoin/src/features/settings/presentation/providers/privacy_providers.dart';
import 'package:quoin/src/features/settings/domain/entities/unlock_prompt.dart';
import 'package:quoin/src/features/settings/domain/repositories/device_auth_repository.dart';
import 'package:quoin_core/quoin_core.dart';

class _Held implements SyncNow {
  final asked = <Set<String>>[];
  final searches = <PcSearch>[];
  final onSearch = <void Function(Set<String>)?>[];
  final ends = <Completer<Result<SyncPass>>>[];

  @override
  Future<Result<SyncPass>> call({
    Map<String, Resolutions> resolutions = const {},
    Set<String> confirm = const {},
    bool onlyConfirmed = false,
    PcSearch search = PcSearch.off,
    void Function(Set<String>)? onSearch,
    void Function(Set<String>)? onAnswered,
  }) {
    asked.add(confirm);
    searches.add(search);
    this.onSearch.add(onSearch);
    final end = Completer<Result<SyncPass>>();
    ends.add(end);
    return end.future;
  }
}

class _HeldFinish implements FinishSync {
  final ends = <Completer<SyncFollowUp>>[];

  @override
  Future<SyncFollowUp> call(SyncPass pass) {
    final end = Completer<SyncFollowUp>();
    ends.add(end);
    return end.future;
  }
}

final _synced = SyncPass(
  pcs: [
    PcSync(
      Pairing(
        endpoint: const SyncEndpoint(host: 'pc.test', port: 1, sha256: 'ab'),
        token: 't',
        pcName: 'PC',
        pairedAt: DateTime.utc(2026),
        confirmed: true,
      ),
      const Ok(SyncDone(toPhone: SyncDetail(), toPc: SyncDetail())),
    ),
  ],
);

void main() {
  late _Held held;
  late _HeldFinish finish;
  late ProviderContainer container;
  late int loads;

  setUp(() {
    held = _Held();
    finish = _HeldFinish();
    loads = 0;
    container = ProviderContainer(
      overrides: [
        syncNowProvider.overrideWithValue(held),
        finishSyncProvider.overrideWithValue(finish),
        ledgerProvider.overrideWith((ref) {
          loads += 1;
          return const Err(StorageFailure());
        }),
      ],
    );
    addTearDown(container.dispose);
  });

  SyncController controller() =>
      container.read(syncControllerProvider.notifier);

  test(
    'a plain sync asked while one runs joins it: one pass, one result',
    () async {
      final opening = controller().sync(onlyConfirmed: true);
      final pulling = controller().sync();
      await pumpEventQueue();
      expect(held.asked, hasLength(1));

      held.ends.single.complete(const Ok(SyncPass(pcs: [])));
      expect(await opening, same(await pulling));
      expect(held.asked, hasLength(1));
    },
  );

  test(
    'a sync carrying a decision waits for the running one, then runs',
    () async {
      final opening = controller().sync(onlyConfirmed: true);
      final confirming = controller().sync(confirm: {'ab'});
      await pumpEventQueue();
      expect(held.asked, hasLength(1));

      held.ends.first.complete(const Ok(SyncPass(pcs: [])));
      await opening;
      await pumpEventQueue();
      expect(held.asked, [
        <String>{},
        {'ab'},
      ]);

      held.ends.last.complete(const Ok(SyncPass(pcs: [])));
      expect(await confirming, isA<Ok<SyncPass>>());
    },
  );

  test('a pass ends with its exchanges; prices follow apart, and their '
      'failure reaches the status', () async {
    container.listen(ledgerProvider, (_, _) {});
    await container.read(ledgerProvider.future);
    final pulling = controller().sync();
    await pumpEventQueue();
    held.ends.single.complete(Ok(_synced));

    expect(await pulling, isA<Ok<SyncPass>>());
    await container.read(ledgerProvider.future);
    final afterPass = loads;
    expect(container.read(syncControllerProvider).finishing, isTrue);
    expect(finish.ends, hasLength(1));

    finish.ends.single.complete(
      const SyncFollowUp(prices: Err(PcUnreachableFailure())),
    );
    await pumpEventQueue();
    final status = container.read(syncControllerProvider);
    expect(status.finishing, isFalse);
    expect(status.followUp?.prices, isA<Err<PricesOutcome>>());
    await container.read(ledgerProvider.future);
    expect(
      loads,
      afterPass + 1,
      reason: 'every valuation reloads once prices and rates are in',
    );
  });

  test('a pull during the silent sync on opening waits for it, then runs '
      'its own pass that may search', () async {
    final opening = controller().sync(onlyConfirmed: true);
    final pulling = controller().sync(search: PcSearch.held);
    await pumpEventQueue();
    expect(held.searches, [PcSearch.off]);

    held.ends.first.complete(const Ok(SyncPass(pcs: [])));
    await opening;
    await pumpEventQueue();
    expect(held.searches, [PcSearch.off, PcSearch.held]);

    final asking = controller().sync(search: PcSearch.held);
    await pumpEventQueue();
    expect(held.searches, hasLength(2), reason: 'a pull joins a pull');

    held.ends.last.complete(const Ok(SyncPass(pcs: [])));
    expect(await pulling, same(await asking));
  });

  test('the status says which PCs a search looks for, until it ends', () async {
    final pulling = controller().sync(search: PcSearch.always);
    await pumpEventQueue();

    held.onSearch.single!({'ab'});
    expect(container.read(syncControllerProvider).searching, {'ab'});
    held.onSearch.single!(const {});
    expect(container.read(syncControllerProvider).searching, isEmpty);

    held.onSearch.single!({'ab'});
    held.ends.single.complete(const Ok(SyncPass(pcs: [])));
    await pulling;
    expect(container.read(syncControllerProvider).searching, isEmpty);
  });

  testWidgets('the sync on opening never searches; a pull does, held', (
    tester,
  ) async {
    final scope = ProviderContainer(
      overrides: [
        krakenPricesProvider.overrideWith(_KrakenOff.new),
        appLockSettingsProvider.overrideWithBuild(
          (ref, _) => (on: false, delay: LockDelay.oneMinute),
        ),
        syncNowProvider.overrideWithValue(held),
        finishSyncProvider.overrideWithValue(finish),
        ledgerProvider.overrideWith((ref) => const Err(StorageFailure())),
        pairingsProvider.overrideWith(
          (ref) async => Ok(Pairings(pcs: [_synced.pcs.single.pairing])),
        ),
      ],
    );
    addTearDown(scope.dispose);
    late WidgetRef widgetRef;
    late BuildContext widgetContext;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: Localizations(
          locale: const Locale('es'),
          delegates: AppLocalizations.localizationsDelegates,
          child: Consumer(
            builder: (context, ref, _) {
              widgetRef = ref;
              widgetContext = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    final opening = syncOnOpen(widgetRef);
    await tester.pump();
    expect(held.searches, [PcSearch.off]);
    held.ends.single.complete(const Ok(SyncPass(pcs: [])));
    await opening;

    final pulling = refreshFromPc(widgetContext, widgetRef);
    await tester.pump();
    expect(held.searches, [PcSearch.off, PcSearch.held]);
    held.ends.last.complete(const Ok(SyncPass(pcs: [])));
    await pulling;
  });

  testWidgets('with the app locked, the sync on opening waits for the '
      'unlock', (tester) async {
    final auth = _PhoneLock();
    final scope = ProviderContainer(
      overrides: [
        krakenPricesProvider.overrideWith(_KrakenOff.new),
        appLockSettingsProvider.overrideWithBuild(
          (ref, _) => (on: true, delay: LockDelay.oneMinute),
        ),
        deviceAuthRepositoryProvider.overrideWithValue(auth),
        syncNowProvider.overrideWithValue(held),
        finishSyncProvider.overrideWithValue(finish),
        ledgerProvider.overrideWith((ref) => const Err(StorageFailure())),
        pairingsProvider.overrideWith(
          (ref) async => Ok(Pairings(pcs: [_synced.pcs.single.pairing])),
        ),
      ],
    );
    addTearDown(scope.dispose);
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: Consumer(
          builder: (context, ref, _) {
            widgetRef = ref;
            return const SizedBox();
          },
        ),
      ),
    );

    final opening = syncOnOpen(widgetRef);
    await tester.pump();
    expect(held.searches, isEmpty, reason: 'nothing may show over the lock');

    final unlocking = scope
        .read(lockProvider.notifier)
        .unlock(
          const UnlockPrompt(title: '', hint: '', reason: '', cancel: ''),
        );
    await tester.pump();
    expect(held.searches, isEmpty, reason: 'still asking');
    auth.answer.complete(const Ok(null));
    await unlocking;
    await tester.pump();
    expect(held.searches, [PcSearch.off]);
    held.ends.single.complete(const Ok(SyncPass(pcs: [])));
    await opening;
  });

  test('a new pass waits for the last one to finish its follow-up', () async {
    final first = controller().sync();
    await pumpEventQueue();
    held.ends.single.complete(Ok(_synced));
    await first;

    final second = controller().sync();
    await pumpEventQueue();
    expect(held.asked, hasLength(1), reason: 'prices still being written');

    finish.ends.single.complete(const SyncFollowUp());
    await pumpEventQueue();
    expect(held.asked, hasLength(2));
    held.ends.last.complete(const Ok(SyncPass(pcs: [])));
    await second;
  });
}

class _PhoneLock implements DeviceAuthRepository {
  final answer = Completer<Result<void>>();

  @override
  Future<Result<bool>> hasLock() async => const Ok(true);

  @override
  Future<Result<void>> authenticate(UnlockPrompt prompt) => answer.future;
}

class _KrakenOff extends KrakenPricesController {
  @override
  bool build() => false;
}
