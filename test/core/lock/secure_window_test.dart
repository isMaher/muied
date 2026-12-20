import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/lock/secure_window.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeWindow implements SecureWindow {
  final calls = <bool>[];
  @override
  Future<void> setSecure(bool secure) async => calls.add(secure);
}

Future<(ProviderContainer, _FakeWindow)> start(bool lock) async {
  SharedPreferences.setMockInitialValues({'lockEnabled': lock});
  final window = _FakeWindow();
  final c = ProviderContainer(
    overrides: [secureWindowProvider.overrideWithValue(window)],
  );
  addTearDown(c.dispose);
  addTearDown(syncSecureWindow(c));
  await c.read(settingsProvider.future);
  return (c, window);
}

void main() {
  test('a stored lock sets the secure flag at start', () async {
    final (_, window) = await start(true);
    expect(window.calls.last, isTrue);
  });

  test('the flag follows the lock toggle', () async {
    final (c, window) = await start(false);
    expect(window.calls, [false]);
    await c.read(settingsProvider.notifier).setLockEnabled(true);
    expect(window.calls, [false, true]);
    await c.read(settingsProvider.notifier).setLockEnabled(false);
    expect(window.calls, [false, true, false]);
  });
}
