import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/providers.dart';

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
  /// replace each other. With refill tracking on, a dose that becomes taken
  /// uses [Medicine.pillsPerDose] pills and one that stops being taken gives
  /// them back. Returns the medicine when this log made it run low: its
  /// pills left dropped from above [Medicine.refillAt] to it or below.
  Future<Medicine?> logDose(
    int medicineId,
    DateTime scheduled, {
    DateTime? takenAt,
    DateTime? skippedAt,
  }) => _db.transaction(() async {
    final before = await _log(medicineId, scheduled);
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
    final wasTaken = before?.takenAt != null;
    final isTaken = takenAt != null;
    if (wasTaken == isTaken) return null;
    return _usePills(medicineId, isTaken ? 1 : -1);
  });

  Future<DoseLog?> _log(int medicineId, DateTime scheduled) =>
      (_db.select(_db.doseLogs)..where(
            (d) =>
                d.medicineId.equals(medicineId) &
                d.scheduledAt.equals(scheduled),
          ))
          .getSingleOrNull();

  /// Subtracts [doses] doses' worth of pills (negative gives them back).
  /// Returns the medicine when it just ran low.
  Future<Medicine?> _usePills(int medicineId, int doses) async {
    final m = await byId(medicineId);
    final left = m?.pillsLeft;
    if (m == null || left == null) return null;
    final after = left - doses * m.pillsPerDose;
    final clamped = after < 0 ? 0 : after;
    await (_db.update(_db.medicines)..where((t) => t.id.equals(medicineId)))
        .write(MedicinesCompanion(pillsLeft: Value(clamped)));
    return left > m.refillAt && clamped <= m.refillAt
        ? m.copyWith(pillsLeft: Value(clamped))
        : null;
  }

  /// "I refilled": sets the pills on hand to [count].
  Future<void> setPillsLeft(int medicineId, int count) async {
    await (_db.update(_db.medicines)..where((t) => t.id.equals(medicineId)))
        .write(MedicinesCompanion(pillsLeft: Value(count < 0 ? 0 : count)));
  }

  /// See [logDose] for the return value.
  Future<Medicine?> markTaken(
    int medicineId,
    DateTime scheduled,
    DateTime takenAt,
  ) => logDose(medicineId, scheduled, takenAt: takenAt);

  Future<void> markSkipped(
    int medicineId,
    DateTime scheduled,
    DateTime skippedAt,
  ) => logDose(medicineId, scheduled, skippedAt: skippedAt);

  /// Undo: the dose goes back to not logged; a taken dose's pills go back.
  Future<void> clearDose(int medicineId, DateTime scheduled) =>
      _db.transaction(() async {
        final before = await _log(medicineId, scheduled);
        if (before == null) return;
        await (_db.delete(
          _db.doseLogs,
        )..where((d) => d.id.equals(before.id))).go();
        if (before.takenAt != null) await _usePills(medicineId, -1);
      });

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

final medicinesRepositoryProvider = Provider<MedicinesRepository>(
  (ref) => MedicinesRepository(ref.watch(appDatabaseProvider)),
);
