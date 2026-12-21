import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/providers.dart';

class AppointmentsRepository {
  AppointmentsRepository(this._db);

  final AppDatabase _db;

  Stream<List<Appointment>> watchUpcoming(DateTime now) =>
      (_db.select(_db.appointments)
            ..where((a) => a.scheduledAt.isBiggerOrEqualValue(now))
            ..orderBy([(a) => OrderingTerm.asc(a.scheduledAt)]))
          .watch();

  Stream<List<Appointment>> watchAll() => (_db.select(
    _db.appointments,
  )..orderBy([(a) => OrderingTerm.asc(a.scheduledAt)])).watch();

  Future<int> add(AppointmentsCompanion appointment) =>
      _db.into(_db.appointments).insert(appointment);

  Future<void> update(Appointment appointment) async {
    await _db.update(_db.appointments).replace(appointment);
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.appointments)..where((a) => a.id.equals(id))).go();
  }

  Future<Appointment?> get(int id) => (_db.select(
    _db.appointments,
  )..where((a) => a.id.equals(id))).getSingleOrNull();
}

final appointmentsRepositoryProvider = Provider<AppointmentsRepository>(
  (ref) => AppointmentsRepository(ref.watch(appDatabaseProvider)),
);
