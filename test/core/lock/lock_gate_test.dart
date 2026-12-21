import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/lock/lock_gate.dart';
import 'package:mouid/core/lock/lock_service.dart';
import 'package:mouid/features/sos/emergency_numbers.dart';
import 'package:mouid/core/platform/uri_launcher.dart';
import 'package:mouid/features/sos/lock_emergency_panel.dart';
import 'package:mouid/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeLock implements LockService {
  FakeLock(this.result, {this.available = true});
  bool result;

  /// False once the phone's screen lock and biometrics are gone.
  bool available;
  int calls = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return result;
  }
}

/// Keeps typed text in its own state, to prove the child stays mounted.
class _Form extends StatefulWidget {
  const _Form();
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    child: Column(
      children: [
        const Text('secret'),
        TextField(key: const Key('field'), controller: _c),
      ],
    ),
  );
}

DateTime now = DateTime(2026, 1, 1, 10);

Widget app(
  FakeLock lock,
  bool enabled, {
  List<Uri>? launched,
  Future<void> Function()? onTurnOff,
}) => ProviderScope(
  overrides: [
    lockServiceProvider.overrideWithValue(lock),
    deviceCountryProvider.overrideWithValue('SA'),
    uriLauncherProvider.overrideWithValue((u) async {
      launched?.add(u);
      return true;
    }),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: LockGate(
      enabled: enabled,
      clock: () => now,
      onTurnOff: onTurnOff,
      emergencyPanel: (onBack) => LockEmergencyPanel(onBack: onBack),
      child: const _Form(),
    ),
  ),
);

Future<void> lifecycle(WidgetTester tester, AppLifecycleState s) async {
  tester.binding.handleAppLifecycleStateChanged(s);
  await tester.pump();
  await tester.pump();
}

/// Valid step-by-step transitions, as the engine reports them.
Future<void> background(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    await lifecycle(tester, s);
  }
}

Future<void> foreground(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    await lifecycle(tester, s);
  }
}

Future<FakeLock> unlocked(WidgetTester tester, {List<Uri>? launched}) async {
  final lock = FakeLock(true);
  await tester.pumpWidget(app(lock, true, launched: launched));
  await tester.pump();
  await tester.pump();
  expect(find.text('secret'), findsOneWidget);
  return lock;
}

void main() {
  setUp(() {
    now = DateTime(2026, 1, 1, 10);
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(
    () => TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );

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

  testWidgets('short trip to the background (camera) does not relock', (
    tester,
  ) async {
    final lock = await unlocked(tester);
    await tester.enterText(find.byKey(const Key('field')), 'half filled');
    lock.result = false;

    await background(tester);
    now = now.add(const Duration(seconds: 20));
    await foreground(tester);

    expect(find.byKey(const Key('lock-screen')), findsNothing);
    expect(find.text('half filled'), findsOneWidget);
    expect(lock.calls, 1);
  });

  testWidgets('long background relocks and keeps the form state', (
    tester,
  ) async {
    final lock = await unlocked(tester);
    await tester.enterText(find.byKey(const Key('field')), 'half filled');
    lock.result = false;

    await background(tester);
    now = now.add(const Duration(seconds: 31));
    await foreground(tester);

    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.text('secret'), findsNothing);
    expect(lock.calls, 2);

    lock.result = true;
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    await tester.pump();
    expect(find.text('half filled'), findsOneWidget);
  });

  testWidgets('content is covered while inactive when lock is on', (
    tester,
  ) async {
    await unlocked(tester);
    await lifecycle(tester, AppLifecycleState.inactive);
    expect(find.byKey(const Key('privacy-cover')), findsOneWidget);
    await lifecycle(tester, AppLifecycleState.resumed);
    expect(find.byKey(const Key('privacy-cover')), findsNothing);
    expect(find.text('secret'), findsOneWidget);
  });

  testWidgets('no cover when lock is off', (tester) async {
    await tester.pumpWidget(app(FakeLock(false), false));
    await lifecycle(tester, AppLifecycleState.inactive);
    expect(find.byKey(const Key('privacy-cover')), findsNothing);
  });

  testWidgets('emergency button dials without unlocking', (tester) async {
    final launched = <Uri>[];
    final lock = FakeLock(false);
    await tester.pumpWidget(app(lock, true, launched: launched));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lock-emergency')));
    await tester.pump();

    expect(find.text('secret'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lock-sos-997')));
    await tester.pump();
    expect(launched.single.toString(), 'tel:997');
    expect(find.text('secret'), findsNothing);

    await tester.tap(find.byKey(const Key('lock-emergency-back')));
    await tester.pump();
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
  });

  testWidgets('passcode removed: offers to turn the lock off', (tester) async {
    final lock = FakeLock(false, available: false);
    var enabled = true;
    late StateSetter rebuild;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (c, set) {
          rebuild = set;
          return app(
            lock,
            enabled,
            onTurnOff: () async => rebuild(() => enabled = false),
          );
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('lock-unavailable')), findsOneWidget);
    expect(find.text('secret'), findsNothing);

    await tester.tap(find.byKey(const Key('lock-turn-off')));
    await tester.pump();
    // A warning step first; nothing is turned off yet.
    expect(enabled, isTrue);
    await tester.tap(find.byKey(const Key('lock-turn-off-confirm')));
    await tester.pump();
    await tester.pump();
    expect(enabled, isFalse);
    expect(find.text('secret'), findsOneWidget);
  });

  testWidgets('a failed unlock with a passcode set offers no way around', (
    tester,
  ) async {
    final lock = FakeLock(false);
    await tester.pumpWidget(app(lock, true, onTurnOff: () async {}));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    expect(find.byKey(const Key('lock-turn-off')), findsNothing);
  });
}
