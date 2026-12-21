import 'package:flutter/material.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/home/home_data.dart';
import 'package:mouid/features/home/home_page.dart';

import '../../support/harness.dart';

void main() {
  test('computeNextDose picks the earliest future time, skips past/ended', () {
    Medicine med(
      int id,
      List<String> times, {
      DateTime? end,
      bool active = true,
    }) => Medicine(
      id: id,
      name: 'm$id',
      dose: '',
      form: '',
      timesOfDay: times,
      startDate: DateTime(2024, 1, 1),
      endDate: end,
      notes: '',
      active: active,
      scheduleType: ScheduleType.daily,
      pillsPerDose: 1,
      refillAt: 7,
    );
    final now = DateTime(2024, 6, 15, 12);
    final d = computeNextDose([
      med(1, ['08:00', '20:00']),
      med(2, ['13:30']),
      med(3, ['12:30'], end: DateTime(2024, 6, 1)),
      med(4, ['12:15'], active: false),
      med(5, []),
    ], now);
    expect(d!.medicine.id, 2);
    expect(d.time, DateTime(2024, 6, 15, 13, 30));
    expect(
      computeNextDose([
        med(1, ['08:00']),
      ], now)!.time,
      DateTime(2024, 6, 16, 8),
    );
    expect(
      computeNextDose([
        med(3, ['12:30'], end: DateTime(2024, 6, 14)),
      ], now),
      isNull,
    );
  });

  testUi('home shows next dose and next appointment', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['08:00', '20:30'],
              startDate: DateTime(2024, 1, 1),
              dose: const Value('500 mg'),
            ),
          );
      await db
          .into(db.appointments)
          .insert(
            AppointmentsCompanion.insert(
              title: 'Cardiology follow-up',
              scheduledAt: DateTime(2024, 6, 18, 10),
            ),
          );
      await db
          .into(db.records)
          .insert(
            RecordsCompanion.insert(
              type: RecordType.lab,
              title: 'Blood test',
              date: DateTime(2024, 6, 1),
            ),
          );
      await db
          .into(db.profiles)
          .insert(ProfilesCompanion.insert(name: const Value('Salma')));
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Salma'), findsOneWidget);
    expect(find.text('Taken'), findsOneWidget);
    expect(find.text('8h 30m'), findsOneWidget);
    expect(find.text('Next up'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(find.text('in 2 days'), findsOneWidget);
    expect(find.textContaining('Metformin'), findsOneWidget);
    expect(find.text('Cardiology follow-up'), findsOneWidget);
    expect(find.text('Blood test'), findsOneWidget);

    await tester.tap(find.text('Blood test'));
    await settle(tester);
    expect(find.text('at /records/1'), findsOneWidget);
  });

  testUi('next dose card shows Refill soon when running low', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['20:30'],
              startDate: DateTime(2024, 1, 1),
              pillsLeft: const Value(7),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.byKey(const Key('refill-soon')), findsOneWidget);
    expect(find.text('Refill soon'), findsOneWidget);
  });

  testUi('no Refill soon chip above the threshold', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['20:30'],
              startDate: DateTime(2024, 1, 1),
              pillsLeft: const Value(8),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Taken'), findsOneWidget);
    expect(find.byKey(const Key('refill-soon')), findsNothing);
  });

  testUi('home empty states', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Add your first record'), findsOneWidget);
    // The 48dp SOS pill pushes this card below the 690px fold.
    await tester.scrollUntilVisible(
      find.text('Add your first reminder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Add your first reminder'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await settle(tester);
    await tester.tap(find.text('SOS'));
    await settle(tester);
    expect(find.text('at /more/sos'), findsOneWidget);
  });

  testUi('home SOS pill is at least 48dp tall', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    final pill = find.ancestor(
      of: find.text('SOS'),
      matching: find.byType(GestureDetector),
    );
    final size = tester.getSize(pill.first);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });

  testUi('home add button sheet goes to /records/new', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Medicine reminder'), findsOneWidget);
    expect(find.text('Appointment'), findsOneWidget);
    await tester.tap(find.text('Add record'));
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.text('at /records/new'), findsOneWidget);
  });

  testUi('taken button logs the dose', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    await tester.tap(find.text('Taken'));
    await settle(tester);
    expect(find.text('Taken, well done'), findsOneWidget);
    final logs = await tester.runAsync(() => db.select(db.doseLogs).get());
    expect(logs, hasLength(1));
  });

  testUi('an unlogged dose stays on the card as overdue, Taken moves on', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    // The clock is 12:00; the 11:48 dose is not logged.
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['11:48', '20:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Overdue by 12 min'), findsOneWidget);
    expect(find.text('Mark it taken or skip it'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Taken'));
    await settle(tester);
    expect(find.text('Overdue by 12 min'), findsNothing);
    expect(find.text('8h 0m'), findsOneWidget);
    expect(find.text('until your next dose'), findsOneWidget);
    final logs = await tester.runAsync(() => db.select(db.doseLogs).get());
    expect(logs!.single.scheduledAt, DateTime(2024, 6, 15, 11, 48));
  });

  testUi('a skipped overdue dose moves on too', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['11:59', '20:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Overdue by 1 min'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.text('8h 0m'), findsOneWidget);
  });

  testUi('a dose logged before a restart shows as done', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    await tester.tap(find.text('Taken'));
    await settle(tester);
    // Restart: a fresh ProviderScope (new container) on the same database.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Taken, well done'), findsOneWidget);
    expect(find.text('Taken'), findsNothing);
  });

  testUi('a skipped dose in the database shows as skipped', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      final id = await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
      await db
          .into(db.doseLogs)
          .insert(
            DoseLogsCompanion.insert(
              medicineId: id,
              scheduledAt: DateTime(2024, 6, 15, 13, 30),
              skippedAt: Value(DateTime(2024, 6, 15, 11)),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text('Taken'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Taken'), findsOneWidget);
    final logs = await tester.runAsync(() => db.select(db.doseLogs).get());
    expect(logs, isEmpty);
  });

  testUi('your week shows 7-day adherence and opens history', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      final id = await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['08:00'],
              startDate: DateTime(2024, 6, 12),
            ),
          );
      // Due: 12th..15th at 08:00 = 4 doses; 3 taken.
      for (final d in [12, 13, 15]) {
        await db
            .into(db.doseLogs)
            .insert(
              DoseLogsCompanion.insert(
                medicineId: id,
                scheduledAt: DateTime(2024, 6, d, 8),
                takenAt: Value(DateTime(2024, 6, d, 8, 5)),
              ),
            );
      }
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Your week'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('3 of 4 doses taken in 7 days'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-week')));
    await settle(tester);
    expect(find.text('at /history'), findsOneWidget);
  });

  testUi('your week is hidden without medicines, shown in Arabic', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Your week'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 6, 15),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db, lang: 'ar');
    expect(find.text('أسبوعك'), findsOneWidget);
    expect(find.text('لا جرعات مستحقة بعد هذا الأسبوع'), findsOneWidget);
  });

  testUi('reminder rows open their item and Back returns Home', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['20:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
      await db
          .into(db.appointments)
          .insert(
            AppointmentsCompanion.insert(
              title: 'Cardiology follow-up',
              scheduledAt: DateTime(2024, 6, 15, 14),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db);
    // Appointment at 14:00 is the focus card; the dose is a row below.
    await tester.tap(find.text('Open appointment'));
    await settle(tester);
    expect(find.text('at /reminders/appointment/1'), findsOneWidget);
    Navigator.of(tester.element(find.text('at /reminders/appointment/1')))
        .pop();
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Metformin'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Metformin'));
    await settle(tester);
    expect(find.text('at /reminders/medicine/1'), findsOneWidget);
    // Back returns Home.
    Navigator.of(tester.element(find.text('at /reminders/medicine/1'))).pop();
    await settle(tester);
    expect(find.text('at /reminders/medicine/1'), findsNothing);
    expect(find.text('Metformin'), findsOneWidget);
  });

  testUi('home renders in ar at 360x690 without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'ميتفورمين بجرعة طويلة جداً للاختبار',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
      await db
          .into(db.appointments)
          .insert(
            AppointmentsCompanion.insert(
              title: 'موعد متابعة مع طبيب القلب في المستشفى',
              scheduledAt: DateTime(2024, 6, 18, 10),
            ),
          );
    });
    await pumpPage(tester, const HomePage(), db: db, lang: 'ar');
    expect(find.text('سجلاتي'), findsOneWidget);
    expect(find.text('سجلاتي'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(find.text('بعد يومين'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('home renders in dark mode', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.records)
          .insert(
            RecordsCompanion.insert(
              type: RecordType.lab,
              title: 'Blood test',
              date: DateTime(2024, 6, 1),
            ),
          );
    });
    await pumpPage(
      tester,
      Theme(
        data: ThemeData(brightness: Brightness.dark),
        child: const HomePage(),
      ),
      db: db,
    );
    expect(find.text('Blood test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<AppDatabase> withDose(WidgetTester tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Metformin',
              timesOfDay: ['13:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
    });
    return db;
  }

  final snackUndo = find.descendant(
    of: find.byType(SnackBar),
    matching: find.text('Undo'),
  );

  testUi('taken can be undone from the snackbar', (tester) async {
    final db = await withDose(tester);
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('1:30 PM'), findsWidgets);
    await tester.tap(find.text('Taken'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1)); // snackbar slides in
    expect(find.text('Dose marked as taken'), findsOneWidget);
    expect(
      await tester.runAsync(() => db.select(db.doseLogs).get()),
      hasLength(1),
    );
    await tester.tap(snackUndo);
    await settle(tester);
    expect(await tester.runAsync(() => db.select(db.doseLogs).get()), isEmpty);
    expect(find.text('Taken, well done'), findsNothing);
    expect(find.text('Taken'), findsOneWidget);
  });

  testUi('skip logs a skipped dose and can be undone inline', (tester) async {
    final db = await withDose(tester);
    await pumpPage(tester, const HomePage(), db: db);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.text('Skipped'), findsOneWidget);
    final logs = await tester.runAsync(() => db.select(db.doseLogs).get());
    expect(logs!.single.skippedAt, isNotNull);
    expect(logs.single.takenAt, isNull);
    await tester.tap(
      find
          .descendant(of: find.byType(ListView), matching: find.text('Undo'))
          .first,
    );
    await settle(tester);
    expect(await tester.runAsync(() => db.select(db.doseLogs).get()), isEmpty);
    expect(find.text('Skip'), findsOneWidget);
  });

  testUi('Arabic card shows one digit system', (tester) async {
    final db = await withDose(tester);
    await pumpPage(tester, const HomePage(), db: db, lang: 'ar');
    expect(find.textContaining('1:30 م'), findsWidgets);
    expect(find.text('1س 30د'), findsOneWidget);
    expect(find.textContaining(RegExp('[٠-٩]')), findsNothing);
  });
}
