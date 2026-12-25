import 'dart:io';

import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quoin/src/app/startup/error_report.dart';
import 'package:quoin/src/core/error/exceptions.dart';

const _secret = 'SELECT * FROM "Trade" WHERE amount = 1234.56';

final _stack = StackTrace.fromString(
  '#0      QuoinDatabase.open (package:quoin/src/x.dart:12:3)\n'
  '#1      main (file:///C:/Users/someone/quoin/lib/main.dart:20:5)\n'
  '#2      _run (/data/user/0/dev.aritzmmartinez.quoin/files/a.dart:1:1)\n'
  '#3      _zone (dart:async/zone.dart:1525:47)\n'
  '<asynchronous suspension>\n'
  'pid: 123, tid: 456, name io.flutter.ui\n'
  '#4      _win (C:\\Users\\someone\\b.dart:2:2)\n',
);

void main() {
  group('cleanStack', () {
    final frames = cleanStack(_stack);

    test('keeps package and dart locations', () {
      expect(frames.first, contains('package:quoin/src/x.dart:12:3'));
      expect(frames, contains(contains('dart:async/zone.dart:1525:47')));
      expect(frames, contains('<asynchronous suspension>'));
    });

    test('replaces every local path', () {
      final text = frames.join('\n');
      expect(text, isNot(contains('someone')));
      expect(text, isNot(contains('/data/')));
      expect(text, isNot(contains('file:')));
      expect(text, isNot(contains(r'C:\')));
      expect(text, contains('<path>'));
    });

    test('drops lines that are not frames', () {
      expect(frames.join('\n'), isNot(contains('pid:')));
    });

    test('keeps at most 40 frames', () {
      final long = StackTrace.fromString(
        [for (var i = 0; i < 100; i++) '#$i      f (package:a/b.dart:1:1)']
            .join('\n'),
      );
      expect(cleanStack(long), hasLength(40));
    });
  });

  group('ErrorFacts', () {
    test('never carries the message or toString', () {
      final facts = ErrorFacts.of('database', StateError(_secret), _stack);
      final report = startupReport(
        failure: facts,
        version: '0.2.0',
        androidSdk: 31,
      );
      expect(report, isNot(contains('1234.56')));
      expect(report, isNot(contains('Trade')));
      expect(report, isNot(contains('SELECT')));
      expect(facts.type, 'StateError');
      expect(facts.code, isNull);
    });

    test('a SQLite error gives its extended code, not its statement', () {
      final error = SqliteException(
        extendedResultCode: 2067,
        message: 'UNIQUE constraint failed: Trade.amount',
        causingStatement: _secret,
        parametersToStatement: ['1234.56'],
      );
      final facts = ErrorFacts.of('database', StorageException(error), null);
      expect(facts.code, 'sqlite 2067');
      expect(facts.type, 'StorageException(SqliteException)');
      final report = startupReport(
        failure: facts,
        version: null,
        androidSdk: null,
      );
      expect(report, isNot(contains('1234.56')));
      expect(report, isNot(contains('UNIQUE')));
    });

    test('a file error gives the OS code, not the path', () {
      const error = FileSystemException(
        'Cannot open',
        '/data/user/0/dev.aritzmmartinez.quoin/app_flutter/quoin.sqlite',
        OSError('No space left on device', 28),
      );
      final facts = ErrorFacts.of('storage', error, null);
      expect(facts.code, 'os 28');
      expect(
        startupReport(failure: facts, version: null, androidSdk: null),
        isNot(contains('quoin.sqlite')),
      );
    });

    test('a platform error code that is not a plain word is left out', () {
      expect(
        ErrorFacts.of('x', PlatformException(code: 'channel-error'), null).code,
        'channel-error',
      );
      expect(
        ErrorFacts.of('x', PlatformException(code: 'a b /c'), null).code,
        isNull,
      );
    });
  });

  test('the report lists only its closed fields', () {
    final report = startupReport(
      failure: ErrorFacts.of('preferences', StateError(_secret), _stack),
      version: '0.2.0',
      androidSdk: 31,
      recent: [ErrorFacts.of('flutter', ArgumentError(_secret), null)],
    );
    final keys = {
      for (final line in report.split('\n').skip(1))
        if (RegExp(r'^\w+:').firstMatch(line) case final m?) m[0],
    };
    expect(keys, {
      'version:',
      'android_api:',
      'stage:',
      'type:',
      'code:',
      'stack:',
    });
    expect(report, contains('version: 0.2.0'));
    expect(report, contains('android_api: 31'));
    expect(report, contains('stage: preferences'));
    expect(report, contains('stage: flutter'));
    expect(report, isNot(contains('1234.56')));
  });

  group('ErrorLog', () {
    test('keeps the newest within its capacity and counts them all', () {
      final log = ErrorLog(capacity: 2);
      for (final source in ['a', 'b', 'c']) {
        log.record(source, StateError('x'), null);
      }
      expect(log.count, 3);
      expect([for (final e in log.entries) e.source], ['b', 'c']);
    });

    test('records framework errors and still presents them', () {
      final previous = FlutterError.onError;
      final dispatcher = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = previous;
        PlatformDispatcher.instance.onError = dispatcher;
      });
      final presented = <FlutterErrorDetails>[];
      FlutterError.onError = presented.add;
      final log = ErrorLog()..install();

      FlutterError.onError!(FlutterErrorDetails(exception: StateError('x')));
      expect(log.entries.single.source, 'flutter');
      expect(presented, hasLength(1));
    });

    test('platform errors are recorded and left unhandled, so logcat shows '
        'them', () {
      final previous = FlutterError.onError;
      final dispatcher = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = previous;
        PlatformDispatcher.instance.onError = dispatcher;
      });
      final log = ErrorLog()..install();

      final handled = PlatformDispatcher.instance.onError!(
        StateError('x'),
        StackTrace.empty,
      );
      expect(handled, isFalse);
      expect(log.entries.single.source, 'platform');
    });
  });
}
