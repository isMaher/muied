import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/home/home_data.dart';
import 'package:mouid/features/home/home_page.dart';

import '../../support/harness.dart';

void main() {
  test('computeNextDose picks the earliest future time, skips past/ended', () {
    Medicine med(int id, List<String> times,
            {DateTime? end, bool active = true}) =>
        Medicine(
            id: id,
            name: 'm$id',
            dose: '',
            form: '',
            timesOfDay: times,
            startDate: DateTime(2024, 1, 1),
            endDate: end,
            notes: '',
            active: active);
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
    expect(computeNextDose([med(1, ['08:00'])], now)!.time,
        DateTime(2024, 6, 16, 8));
    expect(computeNextDose([med(3, ['12:30'], end: DateTime(2024, 6, 14))], now),
        isNull);
  });

  testUi('home shows next dose and next appointment', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.into(db.medicines).insert(MedicinesCompanion.insert(
          name: 'Metformin',
          timesOfDay: ['08:00', '20:30'],
          startDate: DateTime(2024, 1, 1),
          dose: const Value('500 mg')));
      await db.into(db.appointments).insert(AppointmentsCompanion.insert(
          title: 'Cardiology follow-up',
          scheduledAt: DateTime(2024, 6, 18, 10)));
      await db.into(db.records).insert(RecordsCompanion.insert(
          type: RecordType.lab,
          title: 'Blood test',
          date: DateTime(2024, 6, 1)));
      await db
          .into(db.profiles)
          .insert(ProfilesCompanion.insert(name: const Value('Salma')));
    });
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Salma'), findsOneWidget);
    expect(find.text('8h 30m left'), findsOneWidget);
    expect(find.text('in 2 days'), findsOneWidget);
    expect(find.textContaining('Metformin'), findsOneWidget);
    expect(find.text('Cardiology follow-up'), findsOneWidget);
    expect(find.text('Blood test'), findsOneWidget);

    await tester.tap(find.text('Blood test'));
    await settle(tester);
    expect(find.text('at /records/1'), findsOneWidget);
  });

  testUi('home empty states', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    expect(find.text('Add your first record'), findsOneWidget);
    expect(find.text('Add your first reminder'), findsOneWidget);
    await tester.tap(find.text('SOS'));
    await settle(tester);
    expect(find.text('at /more/sos'), findsOneWidget);
  });

  testUi('home add button sheet goes to /records/new', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const HomePage(), db: db);
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('New record'));
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.text('at /records/new'), findsOneWidget);
  });

  testUi('home renders in ar at 360x690 without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.into(db.medicines).insert(MedicinesCompanion.insert(
          name: 'ميتفورمين بجرعة طويلة جداً للاختبار',
          timesOfDay: ['13:30'],
          startDate: DateTime(2024, 1, 1)));
      await db.into(db.appointments).insert(AppointmentsCompanion.insert(
          title: 'موعد متابعة مع طبيب القلب في المستشفى',
          scheduledAt: DateTime(2024, 6, 18, 10)));
    });
    await pumpPage(tester, const HomePage(), db: db, lang: 'ar');
    expect(find.text('سجلاتي'), findsOneWidget);
    expect(find.textContaining('متبقٍ'), findsOneWidget);
    expect(find.text('بعد يومين'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
