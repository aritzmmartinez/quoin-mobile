import 'dart:collection';
import 'dart:io';

import 'package:drift/native.dart' show SqliteException;
// The database runs in a background isolate, so its errors arrive wrapped in
// this class; the code is read from the cause it carries.
// ignore: experimental_member_use
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:quoin/src/core/error/exceptions.dart';

/// An error reduced to the fields a report may carry. Never the message or
/// `toString()` of the error: those can hold SQL, file paths or amounts.
@immutable
class ErrorFacts {
  const ErrorFacts({
    required this.source,
    required this.type,
    required this.code,
    this.reason,
    required this.stack,
  });

  factory ErrorFacts.of(String source, Object error, StackTrace? stack) {
    final cause = _cause(error);
    return ErrorFacts(
      source: source,
      type: identical(cause, error)
          ? '${error.runtimeType}'
          : '${error.runtimeType}(${cause.runtimeType})',
      code: _code(cause),
      reason: cause is ArgumentError
          ? NativeLoadReason.of('${cause.message}')
          : null,
      stack: cleanStack(stack),
    );
  }

  final String source;
  final String type;
  final String? code;
  final NativeLoadReason? reason;
  final List<String> stack;
}

enum NativeLoadReason {
  noAsset('no_asset'),
  libraryNotFound('library_not_found'),
  symbolNotFound('symbol_not_found'),
  mapFailed('map_failed'),
  other('other');

  const NativeLoadReason(this.label);

  factory NativeLoadReason.of(String message) {
    // First: this message ends with the failed symbol lookup it fell back to.
    if (_noAsset.hasMatch(message)) return noAsset;
    if (_libraryNotFound.hasMatch(message)) return libraryNotFound;
    if (_mapFailed.hasMatch(message)) return mapFailed;
    if (_symbolNotFound.hasMatch(message)) return symbolNotFound;
    return other;
  }

  final String label;
}

// The wording of the Dart VM, Flutter's engine and Android's linker.
final _noAsset = RegExp(
  "No asset with id '|Native asset '[^']*' (?:is unavailable|has an empty "
  'mapping|has invalid mapping)',
);
final _libraryNotFound = RegExp('library "[^"]*" not found');
final _mapFailed = RegExp("couldn't (?:map|reserve|zero fill) |mmap failed: ");
final _symbolNotFound = RegExp('undefined symbol: |cannot locate symbol "');

/// `play` or `other`, never the installer's package name.
String installerLabel(String? store) =>
    store == 'com.android.vending' ? 'play' : 'other';

Object _cause(Object error) => switch (error) {
  DriftRemoteException(:final remoteCause) => _cause(remoteCause),
  StorageException(:final cause) => _cause(cause),
  _ => error,
};

final _safeCode = RegExp(r'^[A-Za-z0-9_.-]{1,40}$');

String? _code(Object error) => switch (error) {
  SqliteException(:final extendedResultCode) => 'sqlite $extendedResultCode',
  FileSystemException(:final osError?) => 'os ${osError.errorCode}',
  PlatformException(:final code) when _safeCode.hasMatch(code) => code,
  _ => null,
};

const _maxFrames = 40;

final _frame = RegExp(r'^#\d+\s');
final _fileUri = RegExp(r'file://[^\s)]+');
final _absolutePath = RegExp(r'(?<![\w:./])(?:[A-Za-z]:[\\/]|/)[^\s()]+');

List<String> cleanStack(StackTrace? stack) {
  if (stack == null) return const [];
  return [
    for (final line in '$stack'.split('\n'))
      if (_frame.hasMatch(line) || line.trim() == '<asynchronous suspension>')
        line
            .trim()
            .replaceAll(_fileUri, '<path>')
            .replaceAll(_absolutePath, '<path>'),
  ].take(_maxFrames).toList();
}

class ErrorLog {
  ErrorLog({this.capacity = 20});

  final int capacity;
  final _entries = Queue<ErrorFacts>();

  List<ErrorFacts> get entries => List.unmodifiable(_entries);

  void record(String source, Object error, StackTrace? stack) {
    _entries.addLast(ErrorFacts.of(source, error, stack));
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
  }

  void install() {
    final present = FlutterError.onError;
    FlutterError.onError = (details) {
      record('flutter', details.exception, details.stack);
      (present ?? FlutterError.presentError)(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      record('platform', error, stack);
      return false;
    };
  }
}

String startupReport({
  required ErrorFacts failure,
  required String? version,
  required int? androidSdk,
  required String abi,
  required String? installer,
  List<ErrorFacts> recent = const [],
}) {
  final out = StringBuffer()
    ..writeln('Quoin start-up report')
    ..writeln('version: ${version ?? '-'}')
    ..writeln('android_api: ${androidSdk ?? '-'}')
    ..writeln('abi: $abi')
    ..writeln('installer: ${installer ?? '-'}');
  void facts(ErrorFacts f) {
    out
      ..writeln('stage: ${f.source}')
      ..writeln('type: ${f.type}')
      ..writeln('code: ${f.code ?? '-'}')
      ..writeln('reason: ${f.reason?.label ?? '-'}')
      ..writeln('stack:');
    for (final frame in f.stack) {
      out.writeln('  $frame');
    }
  }

  facts(failure);
  final others = recent.reversed.take(5).toList();
  if (others.isNotEmpty) {
    out.writeln('recent errors:');
    for (final f in others) {
      out.writeln('-');
      facts(f);
    }
  }
  return '$out'.trimRight();
}
