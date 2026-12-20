import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/app.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fails the first [failures] reads, then reads normally.
class _FlakySettings extends SettingsNotifier {
  static int failures = 0;
  @override
  Future<AppSettings> build() async {
    if (failures > 0) {
      failures--;
      throw StateError('prefs unreadable');
    }
    return super.build();
  }
}

AppDatabase memory() {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'onboarded': true}));

  testWidgets('settings read before runApp: first frame is the app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'locale': 'ar'});
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(memory())],
    );
    addTearDown(container.dispose);
    await container.read(settingsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MouidApp()),
    );
    // One frame, no settling: the router app is already up, in Arabic.
    expect(find.byType(MaterialApp), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.routerConfig, isNotNull);
    expect(app.locale, const Locale('ar'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('unreadable settings show an error screen with retry', (
    tester,
  ) async {
    _FlakySettings.failures = 1;
    final container = ProviderContainer(
      overrides: [settingsProvider.overrideWith(_FlakySettings.new)],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(settingsProvider.future),
      throwsStateError,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MouidApp()),
    );
    await tester.pump();
    expect(find.byKey(const Key('settings-error')), findsOneWidget);
    expect(find.text('Muied could not start'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-error')), findsNothing);
    expect(container.read(settingsProvider).value, isNotNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
