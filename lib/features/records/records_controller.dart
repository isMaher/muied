import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import 'data/attachment_picker.dart';
import 'data/attachment_store.dart';
import 'search_normalize.dart';
import 'data/records_repository.dart';

class RecordQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

class RecordTypesNotifier extends Notifier<Set<RecordType>> {
  @override
  Set<RecordType> build() => const {};

  void toggle(RecordType type) {
    final next = {...state};
    if (!next.remove(type)) next.add(type);
    state = next;
  }

  void clear() => state = const {};
}

final recordQueryProvider = NotifierProvider<RecordQueryNotifier, String>(
  RecordQueryNotifier.new,
);
final recordTypesProvider =
    NotifierProvider<RecordTypesNotifier, Set<RecordType>>(
      RecordTypesNotifier.new,
    );

/// Records matching the selected types, newest first, filtered by the query
/// in Dart so Arabic and accented text match.
final filteredRecordsProvider = StreamProvider.autoDispose<List<Record>>((ref) {
  final types = ref.watch(recordTypesProvider);
  final query = normalizeForSearch(ref.watch(recordQueryProvider).trim());
  return ref
      .watch(recordsRepositoryProvider)
      .watchAll(types: types)
      .map(
        (all) => query.isEmpty
            ? all
            : all.where((r) => matchesQuery(r, query)).toList(),
      );
});

final allRecordsCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(recordsRepositoryProvider).watchAll().map((l) => l.length),
);

bool matchesQuery(Record r, String normalizedQuery) {
  for (final field in [
    r.title,
    r.hospital,
    r.doctor,
    r.notes,
    r.specialty ?? '',
    r.diagnosis ?? '',
    r.complaint ?? '',
  ]) {
    if (normalizeForSearch(field).contains(normalizedQuery)) return true;
  }
  return false;
}

final recordProvider = StreamProvider.autoDispose.family<Record?, int>((
  ref,
  id,
) {
  // Re-emit whenever the list changes so detail reflects edits and deletes.
  final repo = ref.watch(recordsRepositoryProvider);
  return repo.watchAll().asyncMap((_) => repo.get(id));
});

final recordAttachmentsProvider = StreamProvider.autoDispose
    .family<List<Attachment>, int>(
      (ref, id) => ref.watch(recordsRepositoryProvider).watchAttachments(id),
    );

String? _nn(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();

class RecordsController extends Notifier<void> {
  @override
  void build() {}

  /// Deletes the record row (attachment rows cascade), then its files.
  /// Files go only after the delete commits, so a failed delete keeps them.
  Future<void> deleteRecord(int id) async {
    final repo = ref.read(recordsRepositoryProvider);
    final store = ref.read(attachmentStoreProvider);
    final attachments = await repo.watchAttachments(id).first;
    await repo.delete(id);
    await _deleteFiles(store, attachments.map((a) => a.filePath));
  }

  /// Best-effort file removal: a leftover file is better than a failed save.
  Future<void> _deleteFiles(
    AttachmentStore store,
    Iterable<String> paths,
  ) async {
    for (final path in paths) {
      try {
        await store.delete(path);
      } catch (_) {}
    }
  }

  /// Creates ([id] null) or updates a record, imports [newFiles] and removes
  /// [removed] attachments (rows and files). Returns the record id.
  ///
  /// Files are copied first, then every row change runs in one transaction.
  /// On failure the copied files are removed; on success the files of
  /// [removed] are deleted after the commit.
  Future<int> save({
    int? id,
    required RecordType type,
    required String title,
    required DateTime date,
    String hospital = '',
    String doctor = '',
    String notes = '',
    String? specialty,
    String? complaint,
    String? investigations,
    String? diagnosis,
    String? medication,
    List<PickedAttachment> newFiles = const [],
    List<Attachment> removed = const [],
  }) async {
    final repo = ref.read(recordsRepositoryProvider);
    final store = ref.read(attachmentStoreProvider);
    final copied = <String>[];
    final int recordId;
    try {
      for (final f in newFiles) {
        copied.add(await store.importFile(f.path, f.name));
      }
      recordId = await repo.transaction(
        () => _writeRows(
          id: id,
          type: type,
          title: title,
          date: date,
          hospital: hospital,
          doctor: doctor,
          notes: notes,
          specialty: specialty,
          complaint: complaint,
          investigations: investigations,
          diagnosis: diagnosis,
          medication: medication,
          newFiles: newFiles,
          copied: copied,
          removed: removed,
        ),
      );
    } catch (_) {
      await _deleteFiles(store, copied);
      rethrow;
    }
    await _deleteFiles(store, removed.map((a) => a.filePath));
    return recordId;
  }

  Future<int> _writeRows({
    required int? id,
    required RecordType type,
    required String title,
    required DateTime date,
    required String hospital,
    required String doctor,
    required String notes,
    required String? specialty,
    required String? complaint,
    required String? investigations,
    required String? diagnosis,
    required String? medication,
    required List<PickedAttachment> newFiles,
    required List<String> copied,
    required List<Attachment> removed,
  }) async {
    final repo = ref.read(recordsRepositoryProvider);
    final int recordId;
    if (id == null) {
      recordId = await repo.add(
        RecordsCompanion.insert(
          type: type,
          title: title,
          date: date,
          hospital: Value(hospital),
          doctor: Value(doctor),
          notes: Value(notes),
          specialty: Value(_nn(specialty)),
          complaint: Value(_nn(complaint)),
          investigations: Value(_nn(investigations)),
          diagnosis: Value(_nn(diagnosis)),
          medication: Value(_nn(medication)),
        ),
      );
    } else {
      final existing = await repo.get(id);
      if (existing == null) throw StateError('Record $id not found');
      await repo.update(
        existing.copyWith(
          type: type,
          title: title,
          date: date,
          hospital: hospital,
          doctor: doctor,
          notes: notes,
          specialty: Value(_nn(specialty)),
          complaint: Value(_nn(complaint)),
          investigations: Value(_nn(investigations)),
          diagnosis: Value(_nn(diagnosis)),
          medication: Value(_nn(medication)),
        ),
      );
      recordId = id;
    }
    for (final a in removed) {
      await repo.deleteAttachment(a.id);
    }
    for (var i = 0; i < newFiles.length; i++) {
      final f = newFiles[i];
      await repo.addAttachment(
        AttachmentsCompanion.insert(
          recordId: recordId,
          filePath: copied[i],
          mimeType: Value(f.mimeType),
          originalName: Value(f.name),
        ),
      );
    }
    return recordId;
  }
}

final recordsControllerProvider = NotifierProvider<RecordsController, void>(
  RecordsController.new,
);
