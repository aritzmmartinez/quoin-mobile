import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/error/exceptions.dart';
import 'package:quoin/src/features/portfolio/data/database/quoin_database.dart';
import 'package:quoin/src/features/portfolio/data/datasources/portfolio_local_datasource.dart';

final supportDirectoryProvider = Provider<Directory>(
  (ref) => throw UnimplementedError('supportDirectoryProvider not overridden'),
);

final deviceIdentityDataSourceProvider = Provider(
  (ref) => DeviceIdentityDataSource(
    ref.watch(quoinDatabaseProvider),
    ref.watch(supportDirectoryProvider),
  ),
);

class DeviceIdentityDataSource {
  const DeviceIdentityDataSource(this._db, this._directory);

  static const fileName = 'install_id';

  final QuoinDatabase _db;
  final Directory _directory;

  File get _file =>
      File('${_directory.path}${Platform.pathSeparator}$fileName');

  Future<String> claim() async {
    try {
      final device = await _db.select(_db.syncDevice).getSingle();
      final claimed = (deviceId: device.deviceId, lastHlc: device.lastHlc);
      if (decideClaim(await _read(), claimed) == null) return device.deviceId;
      final (device: rotated, :retired) = rotateDevice(claimed, uuidV4());
      await _db.transaction(() async {
        await _db
            .update(_db.syncDevice)
            .write(SyncDeviceCompanion(deviceId: Value(rotated.deviceId)));
        if (retired case (:final deviceId, :final seen)) {
          final known = await (_db.select(
            _db.syncPeer,
          )..where((p) => p.deviceId.equals(deviceId))).getSingleOrNull();
          if (known == null) {
            await _db
                .into(_db.syncPeer)
                .insert(
                  SyncPeerCompanion.insert(deviceId: deviceId, seen: seen),
                );
          } else if (compareClock(known.seen, seen) < 0) {
            await (_db.update(_db.syncPeer)
                  ..where((p) => p.deviceId.equals(deviceId)))
                .write(SyncPeerCompanion(seen: Value(seen)));
          }
        }
      });
      await _write(InstallRecord(deviceId: rotated.deviceId));
      return rotated.deviceId;
    } on Exception catch (e) {
      throw StorageException(e);
    }
  }

  Future<void> handedOut(String mark) async {
    try {
      final record = await _read();
      final owner = originOf(mark);
      if (record == null || record.deviceId != owner) return;
      if (laterMark(record.highWater, mark) == record.highWater) return;
      await _write(InstallRecord(deviceId: owner, highWater: mark));
    } on Exception catch (e) {
      throw StorageException(e);
    }
  }

  Future<InstallRecord?> _read() async {
    if (!await _file.exists()) return null;
    final text = (await _file.readAsString()).trim();
    try {
      return InstallRecord.fromJson(jsonDecode(text));
    } on FormatException {
      return text.isEmpty ? null : InstallRecord(deviceId: text);
    }
  }

  Future<void> _write(InstallRecord record) async {
    final partial = File('${_file.path}.tmp');
    await partial.writeAsString(jsonEncode(record.toJson()), flush: true);
    await partial.rename(_file.path);
  }
}
