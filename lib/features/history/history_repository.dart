import 'package:drift/drift.dart';

import '../../core/db/database.dart';

/// Read-only queries for the history screen.
class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  Stream<List<Medicine>> watchMedicines() => _db.select(_db.medicines).watch();

  /// Dose logs scheduled in [from, to).
  Stream<List<DoseLog>> watchLogsBetween(DateTime from, DateTime to) =>
      (_db.select(_db.doseLogs)
            ..where(
              (d) =>
                  d.scheduledAt.isBiggerOrEqualValue(from) &
                  d.scheduledAt.isSmallerThanValue(to),
            ))
          .watch();
}
