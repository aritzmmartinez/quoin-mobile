import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;

import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/sync/data/datasources/device_identity_datasource.dart';
import 'package:quoin/src/features/sync/data/datasources/sync_local_datasource.dart';
import 'package:quoin_core/quoin_core.dart';

import '../../helpers.dart';

void main() {
  late QuoinDatabase db;
  late Directory install;

  setUp(() async {
    db = memoryDatabase();
    install = await Directory.systemTemp.createTemp('install');
  });
  tearDown(() async {
    await db.close();
    await install.delete(recursive: true);
  });

  Future<String> deviceId() async =>
      (await db.select(db.syncDevice).getSingle()).deviceId;

  File file() => File('${install.path}/${DeviceIdentityDataSource.fileName}');

  Object? record() => jsonDecode(file().readAsStringSync());

  test('the first start takes an id and keeps it after', () async {
    final identity = DeviceIdentityDataSource(db, install);

    await identity.claim();
    final taken = await deviceId();
    await identity.claim();

    expect(await deviceId(), taken);
    expect(record(), {'deviceId': taken, 'highWater': null});
    expect(await db.select(db.syncPeer).get(), isEmpty);
  });

  test(
    'an id file written before the mark was kept vouches for its id',
    () async {
      final id = await deviceId();
      file().writeAsStringSync(id);

      expect(await DeviceIdentityDataSource(db, install).claim(), id);
      expect(await deviceId(), id);
    },
  );

  test('a mark handed out is recorded, and never lowered', () async {
    final identity = DeviceIdentityDataSource(db, install);
    final id = await identity.claim();
    final store = SyncLocalDataSource(db);
    final first = await store.stamp();
    final second = await store.stamp();

    await identity.handedOut(second);
    await identity.handedOut(first);

    expect(record(), {'deviceId': id, 'highWater': second});
    expect(await identity.claim(), id);
  });

  test('a mark of another identity is not recorded', () async {
    final identity = DeviceIdentityDataSource(db, install);
    final id = await identity.claim();

    await identity.handedOut('001761600000000-0000-someone-else');

    expect(record(), {'deviceId': id, 'highWater': null});
  });

  test('a database restored behind its handed-out mark takes a new id, '
      'its old one a peer seen up to its own clock', () async {
    final identity = DeviceIdentityDataSource(db, install);
    final old = await identity.claim();
    final store = SyncLocalDataSource(db);
    final restored = await store.stamp();
    final sent = await store.stamp();
    await identity.handedOut(sent);
    // The backup: the database as it stood before the last export.
    await db
        .update(db.syncDevice)
        .write(SyncDeviceCompanion(lastHlc: Value(restored)));

    final fresh = await identity.claim();

    expect(fresh, isNot(old));
    expect(record(), {'deviceId': fresh, 'highWater': null});
    final peer = await db.select(db.syncPeer).getSingle();
    expect(peer.deviceId, old);
    expect(peer.seen, restored);
  });

  test('a copy on another install takes a new id and keeps its data', () async {
    await DeviceIdentityDataSource(db, install).claim();
    final old = await deviceId();
    final store = SyncLocalDataSource(db);
    final last = await store.stamp();
    final elsewhere = await Directory.systemTemp.createTemp('elsewhere');
    addTearDown(() => elsewhere.delete(recursive: true));

    await DeviceIdentityDataSource(db, elsewhere).claim();

    final device = await db.select(db.syncDevice).getSingle();
    expect(device.deviceId, isNot(old));
    expect(device.lastHlc, last);
    final peer = await db.select(db.syncPeer).getSingle();
    expect(peer.deviceId, old);
    expect(peer.seen, last);
    final next = await store.stamp();
    expect(originOf(next), device.deviceId);
    expect(parseHlc(next).ms, greaterThanOrEqualTo(parseHlc(last).ms));
  });

  test('an id file that names another device is a copy too', () async {
    final old = await deviceId();
    File('${install.path}/${DeviceIdentityDataSource.fileName}')
        .writeAsStringSync('another-device');

    await DeviceIdentityDataSource(db, install).claim();

    expect(await deviceId(), isNot(old));
    expect(await db.select(db.syncPeer).get(), isEmpty);
  });
}
