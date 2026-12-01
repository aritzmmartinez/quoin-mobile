import 'package:quoin_core/quoin_core.dart';
import 'package:test/test.dart';

final t = DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch;

String mark(String deviceId, int ms, [int counter = 0]) =>
    formatHlc((ms: ms, counter: counter, deviceId: deviceId));

InstallRecord record(String deviceId, String? highWater) =>
    InstallRecord(deviceId: deviceId, highWater: highWater);

void main() {
  group('decideClaim', () {
    final device = (deviceId: 'phone-a', lastHlc: mark('phone-a', t));

    test('keeps an identity the record names, at or ahead of its mark', () {
      expect(
          decideClaim(record('phone-a', mark('phone-a', t)), device), isNull);
      expect(
        decideClaim(record('phone-a', mark('phone-a', t - 1)), device),
        isNull,
      );
      expect(decideClaim(record('phone-a', null), device), isNull);
    });

    test('rotates with no record', () {
      expect(decideClaim(null, device), RotationReason.noRecord);
    });

    test("rotates a database carrying another installation's identity", () {
      expect(
        decideClaim(record('phone-b', mark('phone-b', t + 9)), device),
        RotationReason.otherDevice,
      );
    });

    test('rotates a database behind what it handed out, by counter too', () {
      expect(
        decideClaim(record('phone-a', mark('phone-a', t, 1)), device),
        RotationReason.behind,
      );
      expect(
        decideClaim(
          record('phone-a', mark('phone-a', t)),
          (deviceId: 'phone-a', lastHlc: null),
        ),
        RotationReason.behind,
      );
    });

    test('compares clocks across identities', () {
      expect(
        decideClaim(
          record('phone-b', mark('phone-b', t)),
          (deviceId: 'phone-b', lastHlc: mark('phone-a', t)),
        ),
        isNull,
      );
      expect(compareClock(mark('zz', t), mark('aa', t + 1)), lessThan(0));
    });
  });

  group('rotateDevice', () {
    test('keeps the clock and retires the old identity, seen up to it', () {
      final rotation = rotateDevice(
        (deviceId: 'phone-b', lastHlc: mark('phone-a', t, 3)),
        'phone-c',
      );
      expect(rotation.device,
          (deviceId: 'phone-c', lastHlc: mark('phone-a', t, 3)));
      expect(
          rotation.retired, (deviceId: 'phone-b', seen: mark('phone-b', t, 3)));
    });

    test('retires nothing for an identity that never issued a mark', () {
      final rotation =
          rotateDevice((deviceId: 'phone-a', lastHlc: null), 'phone-b');
      expect(rotation.device, (deviceId: 'phone-b', lastHlc: null));
      expect(rotation.retired, isNull);
    });
  });

  test('laterMark takes the later clock, either side when one is missing', () {
    expect(laterMark(mark('a', t), mark('a', t + 1)), mark('a', t + 1));
    expect(laterMark(null, mark('a', t)), mark('a', t));
    expect(laterMark(mark('a', t), null), mark('a', t));
    expect(laterMark(null, null), isNull);
  });

  test('a record reads back, and anything else is no record', () {
    final kept = record('phone-a', mark('phone-a', t));
    expect(InstallRecord.fromJson(kept.toJson())?.toJson(), kept.toJson());
    expect(InstallRecord.fromJson(record('phone-a', null).toJson()), isNotNull);
    expect(InstallRecord.fromJson('phone-a'), isNull);
    expect(InstallRecord.fromJson({'deviceId': '', 'highWater': null}), isNull);
    expect(
      InstallRecord.fromJson({'deviceId': 'phone-a', 'highWater': 'x'}),
      isNull,
    );
  });
}
