import 'package:drift/drift.dart';
// drift_dev is a dev dependency; the call below only runs in debug builds,
// so release builds tree-shake it away.
// ignore: depend_on_referenced_packages
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import 'tables.dart';
import 'vault.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [Profiles, Records, Attachments, Medicines, DoseLogs, Appointments],
)
class AppDatabase extends _$AppDatabase {
  /// The on-device database, encrypted at rest (see [Vault.openDatabase]).
  AppDatabase() : super(Vault.openDatabase());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(records, records.specialty);
            await m.addColumn(records, records.complaint);
            await m.addColumn(records, records.investigations);
            await m.addColumn(records, records.diagnosis);
            await m.addColumn(records, records.medication);
            await m.addColumn(medicines, medicines.remarks);
            await m.addColumn(medicines, medicines.recordId);
            await m.addColumn(appointments, appointments.recordId);
            // Keep one row per (medicine, scheduled time), preferring a taken one.
            await customStatement('''
DELETE FROM dose_logs WHERE id NOT IN (
  SELECT COALESCE(
    (SELECT d2.id FROM dose_logs d2
       WHERE d2.medicine_id = d.medicine_id
         AND d2.scheduled_at = d.scheduled_at AND d2.taken_at IS NOT NULL
       ORDER BY d2.id LIMIT 1),
    MIN(d.id))
  FROM dose_logs d GROUP BY d.medicine_id, d.scheduled_at)''');
            // Rebuilt with the current shape, so v3's skipped_at comes in here.
            await m.alterTable(
              TableMigration(doseLogs, newColumns: [doseLogs.skippedAt]),
            );
          }
          if (from == 2) {
            await m.addColumn(doseLogs, doseLogs.skippedAt);
          }
          if (from < 4) {
            // Existing medicines keep their daily schedule (column default).
            await m.addColumn(medicines, medicines.scheduleType);
            await m.addColumn(medicines, medicines.intervalDays);
            await m.addColumn(medicines, medicines.weekdays);
            await m.addColumn(medicines, medicines.intervalHours);
            await m.addColumn(medicines, medicines.hoursFrom);
            await m.addColumn(medicines, medicines.hoursUntil);
          }
          if (from < 5) {
            // Refill tracking stays off (pills_left null) until set.
            await m.addColumn(medicines, medicines.pillsLeft);
            await m.addColumn(medicines, medicines.pillsPerDose);
            await m.addColumn(medicines, medicines.refillAt);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // Catches a missing migration early: the opened schema must match
          // the tables declared in tables.dart.
          if (kDebugMode) await validateDatabaseSchema();
        },
      );
}
