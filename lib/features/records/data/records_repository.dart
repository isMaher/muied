import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/providers.dart';
import '../../../core/models/enums.dart';

class RecordsRepository {
  RecordsRepository(this._db);

  final AppDatabase _db;

  Stream<List<Record>> watchAll({
    String query = '',
    Set<RecordType> types = const {},
  }) {
    final q = query.trim().toLowerCase();
    final select = _db.select(_db.records)
      ..orderBy([
        (r) => OrderingTerm.desc(r.date),
        (r) => OrderingTerm.desc(r.id),
      ]);
    if (types.isNotEmpty) {
      select.where((r) => r.type.isInValues(types));
    }
    if (q.isNotEmpty) {
      final pattern = '%${_escape(q)}%';
      select.where((r) =>
          r.title.lower().like(pattern, escapeChar: r'\') |
          r.hospital.lower().like(pattern, escapeChar: r'\') |
          r.doctor.lower().like(pattern, escapeChar: r'\') |
          r.notes.lower().like(pattern, escapeChar: r'\') |
          r.specialty.lower().like(pattern, escapeChar: r'\') |
          r.diagnosis.lower().like(pattern, escapeChar: r'\') |
          r.complaint.lower().like(pattern, escapeChar: r'\'));
    }
    return select.watch();
  }

  static String _escape(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  /// Runs [action] in one database transaction.
  Future<T> transaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  Future<Record?> get(int id) => (_db.select(_db.records)
        ..where((r) => r.id.equals(id)))
      .getSingleOrNull();

  Future<int> add(RecordsCompanion record) =>
      _db.into(_db.records).insert(record);

  Future<void> update(Record record) async {
    await (_db.update(_db.records)..where((r) => r.id.equals(record.id)))
        .write(RecordsCompanion(
      type: Value(record.type),
      title: Value(record.title),
      date: Value(record.date),
      hospital: Value(record.hospital),
      doctor: Value(record.doctor),
      notes: Value(record.notes),
      specialty: Value(record.specialty),
      complaint: Value(record.complaint),
      investigations: Value(record.investigations),
      diagnosis: Value(record.diagnosis),
      medication: Value(record.medication),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.records)..where((r) => r.id.equals(id))).go();
  }

  Stream<List<Attachment>> watchAttachments(int recordId) =>
      (_db.select(_db.attachments)
            ..where((a) => a.recordId.equals(recordId))
            ..orderBy([(a) => OrderingTerm.asc(a.id)]))
          .watch();

  Future<int> addAttachment(AttachmentsCompanion attachment) =>
      _db.into(_db.attachments).insert(attachment);

  Future<void> deleteAttachment(int id) async {
    await (_db.delete(_db.attachments)..where((a) => a.id.equals(id))).go();
  }
}

final recordsRepositoryProvider = Provider<RecordsRepository>(
  (ref) => RecordsRepository(ref.watch(appDatabaseProvider)),
);
