import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/records/data/attachment_picker.dart';
import 'package:mouid/features/records/data/attachment_store.dart';
import 'package:mouid/features/records/records_controller.dart';

import 'records_test_utils.dart';

import 'package:mouid/features/records/data/records_repository.dart';

void main() {
  late AppDatabase db;
  late FakeAttachmentStore store;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeAttachmentStore();
    c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        attachmentStoreProvider.overrideWithValue(store),
      ],
    );
  });

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('deleteRecord deletes the row and its attachment files', () async {
    final id = await c
        .read(recordsControllerProvider.notifier)
        .save(
          type: RecordType.lab,
          title: 'Blood test',
          date: DateTime(2026, 1, 1),
          newFiles: const [
            PickedAttachment(
              path: '/x/a.pdf',
              name: 'a.pdf',
              mimeType: 'application/pdf',
            ),
            PickedAttachment(
              path: '/x/b.png',
              name: 'b.png',
              mimeType: 'image/png',
            ),
          ],
        );
    expect(store.imported, hasLength(2));
    await c.read(recordsControllerProvider.notifier).deleteRecord(id);
    expect(store.deleted, unorderedEquals(store.imported));
    expect(await c.read(recordsRepositoryProvider).get(id), isNull);
    expect(await db.select(db.attachments).get(), isEmpty);
  });

  test('save with removed attachment deletes its file and row', () async {
    final ctl = c.read(recordsControllerProvider.notifier);
    final id = await ctl.save(
      type: RecordType.visit,
      title: 't',
      date: DateTime(2026, 1, 1),
      newFiles: const [
        PickedAttachment(
          path: '/x/a.pdf',
          name: 'a.pdf',
          mimeType: 'application/pdf',
        ),
      ],
    );
    final atts = await db.select(db.attachments).get();
    await ctl.save(
      id: id,
      type: RecordType.visit,
      title: 't2',
      date: DateTime(2026, 1, 1),
      removed: atts,
    );
    expect(store.deleted, [atts.single.filePath]);
    expect(await db.select(db.attachments).get(), isEmpty);
    expect((await c.read(recordsRepositoryProvider).get(id))!.title, 't2');
  });

  test('deleteRecord removes files only after the row is gone', () async {
    final ctl = c.read(recordsControllerProvider.notifier);
    final id = await ctl.save(
      type: RecordType.lab,
      title: 'x',
      date: DateTime(2026, 1, 1),
      newFiles: const [
        PickedAttachment(
          path: '/x/a.pdf',
          name: 'a.pdf',
          mimeType: 'application/pdf',
        ),
      ],
    );
    final rowsAtDelete = <int>[];
    store.onDelete = (_) async =>
        rowsAtDelete.add((await db.select(db.records).get()).length);
    await ctl.deleteRecord(id);
    expect(rowsAtDelete, [0]);
    expect(store.deleted, store.imported);
  });

  test('failed save removes the files it copied and writes no rows', () async {
    final ctl = c.read(recordsControllerProvider.notifier);
    await expectLater(
      ctl.save(
        id: 999,
        type: RecordType.lab,
        title: 'x',
        date: DateTime(2026, 1, 1),
        newFiles: const [
          PickedAttachment(
            path: '/x/a.pdf',
            name: 'a.pdf',
            mimeType: 'application/pdf',
          ),
          PickedAttachment(
            path: '/x/b.png',
            name: 'b.png',
            mimeType: 'image/png',
          ),
        ],
      ),
      throwsStateError,
    );
    expect(store.imported, hasLength(2));
    expect(store.deleted, unorderedEquals(store.imported));
    expect(await db.select(db.attachments).get(), isEmpty);
  });

  test(
    'copy failure mid-save removes earlier copies and adds no record',
    () async {
      store.failImportAt = 1;
      final ctl = c.read(recordsControllerProvider.notifier);
      await expectLater(
        ctl.save(
          type: RecordType.lab,
          title: 'x',
          date: DateTime(2026, 1, 1),
          newFiles: const [
            PickedAttachment(
              path: '/x/a.pdf',
              name: 'a.pdf',
              mimeType: 'application/pdf',
            ),
            PickedAttachment(
              path: '/x/b.png',
              name: 'b.png',
              mimeType: 'image/png',
            ),
          ],
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(store.deleted, store.imported);
      expect(await db.select(db.records).get(), isEmpty);
      expect(await db.select(db.attachments).get(), isEmpty);
    },
  );

  test('removed attachment keeps its file when the update fails', () async {
    final ctl = c.read(recordsControllerProvider.notifier);
    final id = await ctl.save(
      type: RecordType.visit,
      title: 't',
      date: DateTime(2026, 1, 1),
      newFiles: const [
        PickedAttachment(
          path: '/x/a.pdf',
          name: 'a.pdf',
          mimeType: 'application/pdf',
        ),
      ],
    );
    final atts = await db.select(db.attachments).get();
    await c.read(recordsRepositoryProvider).delete(id);
    await expectLater(
      ctl.save(
        id: id,
        type: RecordType.visit,
        title: 't2',
        date: DateTime(2026, 1, 1),
        removed: atts,
      ),
      throwsStateError,
    );
    expect(store.deleted, isEmpty);
  });

  test('search is Arabic and accent aware', () async {
    final repo = c.read(recordsRepositoryProvider);
    await repo.add(
      RecordsCompanion.insert(
        type: RecordType.visit,
        title: 'زيارة',
        date: DateTime(2026, 1, 1),
        doctor: const Value('د. أحمد'),
      ),
    );
    await repo.add(
      RecordsCompanion.insert(
        type: RecordType.visit,
        title: 'Checkup',
        date: DateTime(2026, 1, 2),
        doctor: const Value('Dr Élodie'),
      ),
    );
    final sub = c.listen(filteredRecordsProvider, (_, _) {});
    c.read(recordQueryProvider.notifier).set('احمد');
    var list = await c.read(filteredRecordsProvider.future);
    expect(list.map((r) => r.title), ['زيارة']);
    c.read(recordQueryProvider.notifier).set('élodie');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    list = await c.read(filteredRecordsProvider.future);
    expect(list.map((r) => r.title), ['Checkup']);
    sub.close();
  });
}
