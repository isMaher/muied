import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/app.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/time/time_format.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps the whole app with an in-memory database and mock preferences.
/// Returns the database so tests can inspect it.
Future<AppDatabase> pumpMouid(
  WidgetTester tester, {
  bool onboarded = true,
  String? locale,
  Size size = const Size(360, 690),
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarded': onboarded,
    'locale': ?locale,
  });
  useWesternDigits();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  // Runs after the test body, outside the fake-async zone.
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db), ...overrides],
      child: const MouidApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

/// testWidgets for tests that use [pumpMouid]. Unmounts the app at the end
/// of the body so the zero-duration timers that drift schedules when its
/// query streams are cancelled fire before the framework checks for pending
/// timers. The unmount runs even when the body fails: a failed expectation
/// used to leave the app mounted with live drift streams, and the test
/// process then hung in teardown instead of reporting the failure.
void testMouid(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });
}
