import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/features/caregiver/caregiver_share.dart';
import 'package:mouid/features/history/history_page.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';

// Saturday 15 June 2024, 21:00.
final now = DateTime(2024, 6, 15, 21);

void main() {
  late AppDatabase db;
  late List<String> shared;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    shared = [];
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
    }
  }

  Future<void> pump(WidgetTester t, {String lang = 'en'}) async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        reminderClockProvider.overrideWithValue(() => now),
        textSharerProvider.overrideWithValue((text) async => shared.add(text)),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: MediaQuery(
            data: const MediaQueryData(alwaysUse24HourFormat: true),
            child: const HistoryPage(),
          ),
        ),
      ),
    );
    await settle(t);
  }

  Future<void> seed() async {
    final id = await db
        .into(db.medicines)
        .insert(
          MedicinesCompanion.insert(
            name: 'Metformin',
            timesOfDay: ['08:00', '20:00'],
            startDate: DateTime(2024, 1, 1),
          ),
        );
    final at = DateTime(2024, 6, 15, 8);
    await db
        .into(db.doseLogs)
        .insert(
          DoseLogsCompanion.insert(
            medicineId: id,
            scheduledAt: at,
            takenAt: Value(at),
          ),
        );
  }

  Future<void> open(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('caregiver-share')));
    await t.pumpAndSettle();
  }

  testWidgets('shares today\'s status after the privacy line', (t) async {
    await t.runAsync(seed);
    await pump(t);
    await open(t);
    expect(
      find.text('This shares medicine names with the person you choose.'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('caregiver-today')));
    await settle(t);
    expect(shared, [
      'Muied — Sat 15 Jun: 1 of 2 doses taken. Missed: Metformin 20:00. '
          'Next: Metformin 08:00 tomorrow.',
    ]);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('shares the weekly summary', (t) async {
    await t.runAsync(seed);
    await pump(t);
    await open(t);
    await t.tap(find.byKey(const ValueKey('caregiver-week')));
    await settle(t);
    expect(shared.single, startsWith('Muied — 9 Jun – 15 Jun: 1 of 14 doses'));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('closing the sheet shares nothing', (t) async {
    await pump(t);
    await open(t);
    await t.tapAt(const Offset(10, 10));
    await settle(t);
    expect(shared, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Arabic sheet and message', (t) async {
    await t.runAsync(seed);
    await pump(t, lang: 'ar');
    await open(t);
    expect(
      find.text('هذا يشارك أسماء أدويتك مع الشخص الذي تختاره.'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('caregiver-today')));
    await settle(t);
    expect(shared.single, startsWith('مُعِدّ — السبت 15 يونيو:'));
    await t.pumpWidget(const SizedBox());
  });
}
