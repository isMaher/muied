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

  Future<int> add(MedicinesCompanion medicine) =>
      _db.into(_db.medicines).insert(medicine);

  Future<void> update(Medicine medicine) async {
    await _db.update(_db.medicines).replace(medicine);
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.medicines)..where((m) => m.id.equals(id))).go();
  }

  /// Idempotent: one row per (medicine, scheduled time).
  Future<void> logDose(
    int medicineId,
    DateTime scheduled, {
    DateTime? takenAt,
  }) async {
    final row = DoseLogsCompanion.insert(
      medicineId: medicineId,
      scheduledAt: scheduled,
      takenAt: Value(takenAt),
    );
    await _db
        .into(_db.doseLogs)
        .insert(
          row,
          onConflict: DoUpdate(
            (_) => DoseLogsCompanion(takenAt: Value(takenAt)),
            target: [_db.doseLogs.medicineId, _db.doseLogs.scheduledAt],
          ),
        );
  }

  Future<void> markTaken(
    int medicineId,
    DateTime scheduled,
    DateTime takenAt,
  ) => logDose(medicineId, scheduled, takenAt: takenAt);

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
