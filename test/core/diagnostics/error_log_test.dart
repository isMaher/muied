import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/diagnostics/error_log.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('muied-log'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('no file until something is logged', () async {
    final log = ErrorLog(() async => dir);
    expect(await log.readyFile(), isNull);
  });

  test('appends type, message and stack', () async {
    final log = ErrorLog(() async => dir);
    await log.append(
      StateError('boom'),
      StackTrace.fromString('#0 main'),
      at: DateTime.utc(2026, 1, 2, 3, 4, 5),
    );
    await log.append(const FormatException('bad'), null);
    final text = await (await log.readyFile())!.readAsString();
    expect(text, startsWith('--- 2026-01-02T03:04:05.000Z StateError\n'));
    expect(text, contains('Bad state: boom\n#0 main\n'));
    expect(text, contains('FormatException'));
  });

  test('long messages are cut short', () async {
    final log = ErrorLog(() async => dir, maxMessage: 10);
    await log.append(Exception('x' * 100), null);
    final text = await (await log.readyFile())!.readAsString();
    expect(text, isNot(contains('x' * 20)));
    expect(text, contains('…'));
  });

  test('file stays under the cap and keeps the newest whole entries', () async {
    final log = ErrorLog(() async => dir, maxChars: 400);
    for (var i = 0; i < 50; i++) {
      await log.append(Exception('error $i'), StackTrace.fromString('#0 f$i'));
    }
    final text = await (await log.readyFile())!.readAsString();
    expect(text.length, lessThanOrEqualTo(400));
    expect(text, startsWith('--- '));
    expect(text, contains('error 49'));
    expect(text, isNot(contains('error 0\n')));
  });
}
