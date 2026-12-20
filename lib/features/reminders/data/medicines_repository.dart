import 'package:drift/drift.dart';

import '../../../core/db/database.dart';

class MedicinesRepository {
  MedicinesRepository(this._db);

  final AppDatabase _db;

  Stream<List<Medicine>> watchAll() => (_db.select(
    _db.medicines,
  )..orderBy([(m) => OrderingTerm.asc(m.name)])).watch();

  /// Active medicines whose end date (if any) is not before today.
  Stream<List<Medicine>> watchActive(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return (_db.select(_db.medicines)
          ..where(
            (m) =>
                m.active.equals(true) &
                (m.endDate.isNull() | m.endDate.isBiggerOrEqualValue(today)),
          )
          ..orderBy([(m) => OrderingTerm.asc(m.name)]))
        .watch();
  }

  Future<Medicine?> byId(int id) => (_db.select(
    _db.medicines,
  )..where((m) => m.id.equals(id))).getSingleOrNull();

  Future<int> add(MedicinesCompanion medicine) =>
      _db.into(_db.medicines).insert(medicine);

  Future<void> update(Medicine medicine) async {
    await _db.update(_db.medicines).replace(medicine);
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.medicines)..where((m) => m.id.equals(id))).go();
  }

  /// Idempotent: one row per (medicine, scheduled time). Taken and skipped
  /// replace each other.
  Future<void> logDose(
    int medicineId,
    DateTime scheduled, {
    DateTime? takenAt,
    DateTime? skippedAt,
  }) async {
    final row = DoseLogsCompanion.insert(
      medicineId: medicineId,
      scheduledAt: scheduled,
      takenAt: Value(takenAt),
      skippedAt: Value(skippedAt),
    );
    await _db
        .into(_db.doseLogs)
        .insert(
          row,
          onConflict: DoUpdate(
            (_) => DoseLogsCompanion(
              takenAt: Value(takenAt),
              skippedAt: Value(skippedAt),
            ),
            target: [_db.doseLogs.medicineId, _db.doseLogs.scheduledAt],
          ),
        );
  }

  Future<void> markTaken(
    int medicineId,
    DateTime scheduled,
    DateTime takenAt,
  ) => logDose(medicineId, scheduled, takenAt: takenAt);

  Future<void> markSkipped(
    int medicineId,
    DateTime scheduled,
    DateTime skippedAt,
  ) => logDose(medicineId, scheduled, skippedAt: skippedAt);

  /// Undo: the dose goes back to not logged.
  Future<void> clearDose(int medicineId, DateTime scheduled) async {
    await (_db.delete(_db.doseLogs)..where(
          (d) =>
              d.medicineId.equals(medicineId) & d.scheduledAt.equals(scheduled),
        ))
        .go();
  }

  /// Dose logs (taken or skipped) scheduled at or after [from].
  Stream<List<DoseLog>> watchDosesSince(DateTime from) =>
      (_db.select(_db.doseLogs)
            ..where((d) => d.scheduledAt.isBiggerOrEqualValue(from))
            ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)]))
          .watch();

  Stream<List<DoseLog>> watchDosesForDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return (_db.select(_db.doseLogs)
          ..where(
            (d) =>
                d.scheduledAt.isBiggerOrEqualValue(start) &
                d.scheduledAt.isSmallerThanValue(end),
          )
          ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)]))
        .watch();
  }
}
