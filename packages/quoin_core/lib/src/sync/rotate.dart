import 'package:quoin_core/src/sync/hlc.dart';

final class InstallRecord {
  const InstallRecord({required this.deviceId, this.highWater});

  static InstallRecord? fromJson(Object? json) => switch (json) {
        {'deviceId': final String deviceId, 'highWater': final String? mark}
            when deviceId.isNotEmpty && (mark == null || isHlc(mark)) =>
          InstallRecord(deviceId: deviceId, highWater: mark),
        _ => null,
      };

  final String deviceId;
  final String? highWater;

  Map<String, Object?> toJson() =>
      {'deviceId': deviceId, 'highWater': highWater};
}

typedef ClaimedDevice = ({String deviceId, String? lastHlc});

enum RotationReason { noRecord, otherDevice, behind }

int compareClock(String a, String b) {
  final left = parseHlc(a);
  final right = parseHlc(b);
  final byMs = left.ms.compareTo(right.ms);
  return byMs != 0 ? byMs : left.counter.compareTo(right.counter);
}

String? laterMark(String? a, String? b) {
  if (a == null) return b;
  if (b == null) return a;
  return compareClock(a, b) >= 0 ? a : b;
}

RotationReason? decideClaim(InstallRecord? record, ClaimedDevice device) {
  if (record == null) return RotationReason.noRecord;
  if (record.deviceId != device.deviceId) return RotationReason.otherDevice;
  final highWater = record.highWater;
  if (highWater == null) return null;
  final last = device.lastHlc;
  if (last == null || compareClock(last, highWater) < 0) {
    return RotationReason.behind;
  }
  return null;
}

typedef Rotation = ({
  ClaimedDevice device,
  ({String deviceId, String seen})? retired,
});

Rotation rotateDevice(ClaimedDevice device, String newId) {
  final last = device.lastHlc;
  return (
    device: (deviceId: newId, lastHlc: last),
    retired: last == null
        ? null
        : (
            deviceId: device.deviceId,
            seen: formatHlc((
              ms: parseHlc(last).ms,
              counter: parseHlc(last).counter,
              deviceId: device.deviceId,
            )),
          ),
  );
}
