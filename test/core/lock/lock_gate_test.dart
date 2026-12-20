import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/lock/lock_gate.dart';
import 'package:mouid/core/lock/lock_service.dart';

class FakeLock implements LockService {
  FakeLock(this.result);
  bool result;
  int calls = 0;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return result;
  }
}

Widget app(FakeLock lock, bool enabled) => ProviderScope(
      overrides: [lockServiceProvider.overrideWithValue(lock)],
      child: MaterialApp(
          home: LockGate(enabled: enabled, child: const Text('secret'))),
    );

void main() {
  testWidgets('lock gate blocks until authenticate true', (tester) async {
    final lock = FakeLock(false);
    await tester.pumpWidget(app(lock, true));
    await tester.pump();
    expect(find.text('secret'), findsNothing);
    expect(lock.calls, 1);

    lock.result = true;
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    await tester.pump();
    expect(find.text('secret'), findsOneWidget);
  });

  testWidgets('lock gate is transparent when disabled', (tester) async {
    final lock = FakeLock(false);
    await tester.pumpWidget(app(lock, false));
    expect(find.text('secret'), findsOneWidget);
    expect(lock.calls, 0);
  });
}
