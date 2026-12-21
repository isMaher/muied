import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/records/data/attachment_picker.dart';
import 'package:mouid/features/records/records_controller.dart';
import 'package:mouid/features/records/records_page.dart' show searchDebounce;

import 'records_test_utils.dart';

Future<int> _add(
  Harness h,
  String title, {
  RecordType type = RecordType.visit,
  DateTime? date,
  String doctor = '',
}) => h.db
    .into(h.db.records)
    .insert(
      RecordsCompanion.insert(
        type: type,
        title: title,
        date: date ?? DateTime(2026, 3, 1),
        doctor: Value(doctor),
      ),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 2; i++) {
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  }
  await t.pumpAndSettle();
}

void _tw(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await body(t);
    // Unmount so drift stream timers are cancelled before invariants run.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}

void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() => h.router.dispose());

  _tw('empty state shows add button', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    expect(find.text('No records yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('records-empty-add')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('records-empty-add')));
    await _settle(t);
    expect(find.text('New record'), findsOneWidget);
  });

  _tw('search filters list', (t) async {
    await _add(h, 'Blood test', doctor: 'Dr Élodie');
    await _add(h, 'Knee scan');
    await t.pumpWidget(h.app());
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
    expect(find.text('Knee scan'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('records-search')), 'élodie');
    await t.pump(searchDebounce);
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
    expect(find.text('Knee scan'), findsNothing);
  });

  _tw('type chips filter list', (t) async {
    await _add(h, 'Blood test', type: RecordType.lab);
    await _add(h, 'Knee scan', type: RecordType.imaging);
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('type-chip-lab')));
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
    expect(find.text('Knee scan'), findsNothing);
    await t.tap(find.byKey(const ValueKey('type-chip-all')));
    await _settle(t);
    expect(find.text('Knee scan'), findsOneWidget);
  });

  _tw('form requires title and date', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    expect(find.text('Required'), findsOneWidget);
    expect(await t.runAsync(() => h.db.select(h.db.records).get()), isEmpty);
  });

  _tw('saving creates record and returns to list', (t) async {
    h.picker.files = const [
      PickedAttachment(
        path: '/x/scan.png',
        name: 'scan.png',
        mimeType: 'image/png',
      ),
    ];
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Flu visit');
    await t.ensureVisible(find.byKey(const ValueKey('add-file')));
    await t.tap(find.byKey(const ValueKey('add-file')));
    await _settle(t);
    expect(find.text('scan.png'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('save-record')));
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    final rows = await t.runAsync(() => h.db.select(h.db.records).get());
    expect(rows!.single.title, 'Flu visit');
    expect(h.store.imported, hasLength(1));
    expect(find.text('Flu visit'), findsOneWidget);
    expect(find.text('New record'), findsNothing);
  });

  _tw('edit updates record', (t) async {
    final id = await _add(h, 'Old title');
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/$id/edit');
    await _settle(t);
    expect(find.text('Edit record'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'New title');
    await t.ensureVisible(find.byKey(const ValueKey('save-record')));
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    final rows = await t.runAsync(() => h.db.select(h.db.records).get());
    expect(rows!.single.title, 'New title');
  });

  _tw('delete asks confirm then removes record and its files', (t) async {
    final id = await _add(h, 'Doomed');
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'f1.pdf',
            originalName: const Value('f1.pdf'),
          ),
        );
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('Doomed'));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('more-record')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('delete-record')));
    await _settle(t);
    expect(find.text('Delete this record?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await _settle(t);
    expect(h.store.deleted, isEmpty);
    await t.tap(find.byKey(const ValueKey('more-record')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('delete-record')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('confirm-delete')));
    await _settle(t);
    expect(h.store.deleted, ['f1.pdf']);
    expect(await t.runAsync(() => h.db.select(h.db.records).get()), isEmpty);
    expect(find.text('Doomed'), findsNothing);
  });

  _tw('detail shows attachments and opens image preview', (t) async {
    final id = await _add(h, 'With scan');
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'p.png',
            mimeType: const Value('image/png'),
            originalName: const Value('p.png'),
          ),
        );
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'r.pdf',
            mimeType: const Value('application/pdf'),
            originalName: const Value('r.pdf'),
          ),
        );
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('With scan'));
    await _settle(t);
    expect(find.text('p.png'), findsOneWidget);
    expect(find.text('r.pdf'), findsOneWidget);
    await t.tap(find.text('p.png'));
    await _settle(t);
    expect(find.byKey(const ValueKey('image-preview')), findsOneWidget);
  });

  _tw('image preview decodes at screen size, not full resolution', (t) async {
    final id = await _add(h, 'With scan');
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'p.png',
            mimeType: const Value('image/png'),
            originalName: const Value('p.png'),
          ),
        );
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('With scan'));
    await _settle(t);
    await t.tap(find.text('p.png'));
    await _settle(t);
    final img = t.widget<Image>(
      find.byKey(const ValueKey('image-preview-image')),
    );
    expect(img.image, isA<ResizeImage>());
    expect((img.image as ResizeImage).width, 1600);
  });

  _tw('PDF attachment opens in the system viewer', (t) async {
    final dir = (await t.runAsync(
      () => Directory.systemTemp.createTemp('rec'),
    ))!;
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/r.pdf');
    await t.runAsync(() => file.writeAsBytes([37, 80, 68, 70]));
    h.store.files['r.pdf'] = file;
    final id = await _add(h, 'With pdf');
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'r.pdf',
            mimeType: const Value('application/pdf'),
            originalName: const Value('Report.pdf'),
          ),
        );
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('With pdf'));
    await _settle(t);
    await t.tap(find.text('Report.pdf'));
    await _settle(t);
    expect(h.opened, [(file.path, 'Report.pdf')]);
    // The decrypted temp copy is handed back for deletion.
    expect(h.store.released, [file.path]);
  });

  _tw('missing PDF file shows a message instead of failing', (t) async {
    final id = await _add(h, 'With pdf');
    await h.db
        .into(h.db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: id,
            filePath: 'gone.pdf',
            mimeType: const Value('application/pdf'),
            originalName: const Value('gone.pdf'),
          ),
        );
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('With pdf'));
    await _settle(t);
    await t.tap(find.text('gone.pdf'));
    await _settle(t);
    expect(h.opened, isEmpty);
    expect(find.text('This file could not be opened.'), findsOneWidget);
  });

  _tw('save failure shows a message and keeps the form', (t) async {
    h.picker.files = const [
      PickedAttachment(
        path: '/x/scan.png',
        name: 'scan.png',
        mimeType: 'image/png',
      ),
    ];
    h.store.failImportAt = 0;
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Flu visit');
    await t.ensureVisible(find.byKey(const ValueKey('add-file')));
    await t.tap(find.byKey(const ValueKey('add-file')));
    await _settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('save-record')));
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    expect(find.text('The record was not saved. Try again.'), findsOneWidget);
    expect(find.text('New record'), findsOneWidget);
    expect(await t.runAsync(() => h.db.select(h.db.records).get()), isEmpty);
  });

  _tw('more details save, show on detail and are searchable', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Chest visit');
    await t.enterText(
      find.byKey(const ValueKey('field-specialty')),
      'Cardiology',
    );
    await t.ensureVisible(find.byKey(const ValueKey('more-details')));
    await t.tap(find.text('More details'));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-diagnosis')), 'Angina');
    await t.ensureVisible(find.byKey(const ValueKey('save-record')));
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('records-search')), 'angina');
    await t.pump(searchDebounce);
    await _settle(t);
    expect(find.text('Chest visit'), findsOneWidget);
    await t.tap(find.text('Chest visit'));
    await _settle(t);
    expect(find.text('Cardiology'), findsOneWidget);
    expect(find.text('Angina'), findsOneWidget);
    expect(find.text('Complaint'), findsNothing);
  });

  _tw('remind saves the record then opens the reminder form', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Rx visit');
    await t.ensureVisible(find.byKey(const ValueKey('remind-record')));
    await t.tap(find.byKey(const ValueKey('remind-record')));
    await _settle(t);
    final rows = await t.runAsync(() => h.db.select(h.db.records).get());
    expect(rows!.single.title, 'Rx visit');
    expect(find.text('reminder:${rows.single.id}'), findsOneWidget);
  });

  _tw('detail remind opens the reminder form for the record', (t) async {
    final id = await _add(h, 'Follow up');
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.text('Follow up'));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('detail-remind')));
    await _settle(t);
    expect(find.text('reminder:$id'), findsOneWidget);
  });

  testWidgets('load error shows a friendly message, not the exception', (
    t,
  ) async {
    final eh = Harness(
      overrides: [
        filteredRecordsProvider.overrideWith(
          (ref) => Stream.error(StateError('SqliteException(1): boom')),
        ),
      ],
    );
    addTearDown(eh.router.dispose);
    await _add(eh, 'Hidden');
    await t.pumpWidget(eh.app());
    await _settle(t);
    expect(find.byKey(const ValueKey('records-error')), findsOneWidget);
    expect(find.textContaining('SqliteException'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  _tw('no matches state offers to clear the filter', (t) async {
    await _add(h, 'Blood test', type: RecordType.lab);
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('type-chip-imaging')));
    await _settle(t);
    expect(find.text('No matching records'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('records-clear')));
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
  });

  _tw('search waits 250 ms, then the clear button empties it', (t) async {
    await _add(h, 'Blood test');
    await _add(h, 'Knee scan');
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('records-search')), 'knee');
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Blood test'), findsOneWidget);
    await t.pump(searchDebounce);
    await _settle(t);
    expect(find.text('Blood test'), findsNothing);
    await t.tap(find.byKey(const ValueKey('records-search-clear')));
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
    expect(find.text('Knee scan'), findsOneWidget);
    expect(find.byKey(const ValueKey('records-search-clear')), findsNothing);
    final field = t.widget<TextField>(
      find.byKey(const ValueKey('records-search')),
    );
    expect(field.controller!.text, isEmpty);
  });

  _tw('clear filters also clears the search word', (t) async {
    await _add(h, 'Blood test', type: RecordType.lab);
    await t.pumpWidget(h.app());
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('records-search')), 'zzz');
    await t.pump(searchDebounce);
    await _settle(t);
    expect(find.text('No matching records'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('records-clear')));
    await _settle(t);
    expect(find.text('Blood test'), findsOneWidget);
    final field = t.widget<TextField>(
      find.byKey(const ValueKey('records-search')),
    );
    expect(field.controller!.text, isEmpty);
  });

  _tw('record form asks before dropping unsaved changes', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    // Clean form: Cancel leaves at once.
    await t.tap(find.byKey(const ValueKey('cancel-record')));
    await _settle(t);
    expect(find.text('New record'), findsNothing);

    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Draft');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('records-back')));
    await _settle(t);
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('discard-keep')));
    await _settle(t);
    expect(find.text('New record'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cancel-record')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('discard-confirm')));
    await _settle(t);
    expect(find.text('New record'), findsNothing);
    expect(await t.runAsync(() => h.db.select(h.db.records).get()), isEmpty);
  });

  _tw('saving a changed record does not ask', (t) async {
    await t.pumpWidget(h.app());
    await _settle(t);
    h.router.push('/records/new');
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('field-title')), 'Saved one');
    await t.ensureVisible(find.byKey(const ValueKey('save-record')));
    await t.tap(find.byKey(const ValueKey('save-record')));
    await _settle(t);
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.text('Saved one'), findsOneWidget);
  });

  group('Arabic 360x690', () {
    Future<Harness> arabic(WidgetTester t) async {
      t.view.physicalSize = const Size(360 * 2, 690 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final ar = Harness(locale: const Locale('ar'));
      addTearDown(ar.router.dispose);
      return ar;
    }

    const longTitle = 'تحليل دم طويل جداً جداً جداً جداً جداً جداً جداً جداً';

    Future<int> seed(Harness ar) async {
      final id = await _add(
        ar,
        longTitle,
        type: RecordType.lab,
        doctor: 'د. عبدالرحمن بن محمد الطويل جداً',
      );
      await _add(ar, 'زيارة', date: DateTime(2026, 2, 3));
      await ar.db
          .into(ar.db.attachments)
          .insert(
            AttachmentsCompanion.insert(
              recordId: id,
              filePath: 'p.png',
              mimeType: const Value('image/png'),
              originalName: const Value('صورة-الأشعة-الطويلة-جداً-جداً.png'),
            ),
          );
      await ar.db
          .update(ar.db.records)
          .write(
            const RecordsCompanion(complaint: Value('صداع مستمر منذ أسبوع')),
          );
      return id;
    }

    Future<void> done(WidgetTester t) async {
      expect(t.takeException(), isNull);
    }

    _tw('list', (t) async {
      final ar = await arabic(t);
      t.view.physicalSize = const Size(360 * 2, 690 * 2);
      await seed(ar);
      await t.pumpWidget(ar.app());
      await _settle(t);
      expect(find.text('السجلات'), findsWidgets);
      expect(
        Directionality.of(t.element(find.byType(Scaffold).first)),
        TextDirection.rtl,
      );
      expect(find.text('إضافة سجل'), findsOneWidget);
      await done(t);
    });

    _tw('detail', (t) async {
      final ar = await arabic(t);
      t.view.physicalSize = const Size(360 * 2, 690 * 2);
      final id = await seed(ar);
      await t.pumpWidget(ar.app());
      await _settle(t);
      ar.router.push('/records/$id');
      await _settle(t);
      expect(find.text('الشكوى'), findsOneWidget);
      expect(find.text('تعديل'), findsOneWidget);
      await done(t);
    });

    _tw('form', (t) async {
      final ar = await arabic(t);
      t.view.physicalSize = const Size(360 * 2, 690 * 2);
      final id = await seed(ar);
      await t.pumpWidget(ar.app());
      await _settle(t);
      ar.router.push('/records/$id/edit');
      await _settle(t);
      expect(find.text('تعديل السجل'), findsOneWidget);
      expect(find.text('إلغاء'), findsOneWidget);
      expect(find.text('حفظ'), findsOneWidget);
      await done(t);
    });
  });
}
