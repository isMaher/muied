import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/app.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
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
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(() async {
    // Let drift stream timers drain before closing.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
  await tester.pumpWidget(ProviderScope(
    overrides: [appDatabaseProvider.overrideWithValue(db), ...overrides],
    child: const MouidApp(),
  ));
  await tester.pumpAndSettle();
  return db;
}
