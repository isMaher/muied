import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Local, size-capped log of uncaught errors. Nothing leaves the device unless
/// the user exports the file from Settings.
///
/// Each entry holds a timestamp, the error type, its message (cut short) and
/// the stack trace. No record content is written on purpose.
class ErrorLog {
  ErrorLog(this._dir, {this.maxChars = 64 * 1024, this.maxMessage = 300});

  static const fileName = 'muied-errors.log';

  /// Shared instance, backed by the app support directory.
  static final instance = ErrorLog(getApplicationSupportDirectory);

  final Future<Directory> Function() _dir;
  final int maxChars;
  final int maxMessage;
  Future<void> _queue = Future.value();

  Future<File> file() async => File(p.join((await _dir()).path, fileName));

  /// Appends one entry. Never throws: logging must not cause a new error.
  Future<void> append(Object error, StackTrace? stack, {DateTime? at}) {
    final entry = _format(error, stack, at ?? DateTime.now());
    return _queue = _queue.then((_) => _write(entry)).catchError((Object _) {});
  }

  String _format(Object error, StackTrace? stack, DateTime at) {
    var message = error.toString();
    if (message.length > maxMessage) {
      message = '${message.substring(0, maxMessage)}…';
    }
    final trace = (stack ?? StackTrace.empty).toString().trimRight();
    return '--- ${at.toUtc().toIso8601String()} ${error.runtimeType}\n'
        '$message\n$trace\n';
  }

  Future<void> _write(String entry) async {
    final f = await file();
    await f.parent.create(recursive: true);
    final old = await f.exists() ? await f.readAsString() : '';
    var text = old + entry;
    if (text.length > maxChars) {
      // Keep the newest entries; drop from the oldest whole entry boundary.
      text = text.substring(text.length - maxChars);
      final cut = text.indexOf('\n--- ');
      if (cut >= 0) text = text.substring(cut + 1);
    }
    await f.writeAsString(text, flush: true);
  }

  /// Waits for pending writes, then returns the file if it has entries.
  Future<File?> readyFile() async {
    await _queue;
    final f = await file();
    return await f.exists() && await f.length() > 0 ? f : null;
  }

  /// Routes Flutter and platform errors into this log.
  void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      append(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      if (kDebugMode) debugPrint('Uncaught: $error\n$stack');
      append(error, stack);
      return true;
    };
  }
}

final errorLogProvider = Provider<ErrorLog>((ref) => ErrorLog.instance);
