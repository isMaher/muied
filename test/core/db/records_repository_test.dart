import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/records/data/records_repository.dart';

void main() {
  late AppDatabase db;
  late RecordsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = RecordsRepository(db);
  });
  tearDown(() => db.close());

  RecordsCompanion rec(
    String title,
    DateTime date, {
    RecordType type = RecordType.visit,
    String hospital = '',
    String doctor = '',
    String notes = '',
  }) => RecordsCompanion.insert(
    type: type,
    title: title,
    date: date,
    hospital: Value(hospital),
    doctor: Value(doctor),
    notes: Value(notes),
  );

  test('watchAll filters by query and type', () async {
    await repo.add(
      rec(
        'Blood test',
        DateTime(2024, 1, 1),
        type: RecordType.lab,
        hospital: 'King Khalid',
      ),
    );
    await repo.add(rec('Checkup', DateTime(2024, 2, 1), doctor: 'Dr Salma'));
    await repo.add(
      rec(
        'X-ray',
        DateTime(2024, 3, 1),
        type: RecordType.imaging,
        notes: 'left ARM',
      ),
    );

    expect((await repo.watchAll(query: 'khalid').first).map((r) => r.title), [
      'Blood test',
    ]);
    expect((await repo.watchAll(query: 'SALMA').first).map((r) => r.title), [
      'Checkup',
    ]);
    expect((await repo.watchAll(query: 'arm').first).map((r) => r.title), [
      'X-ray',
    ]);
    expect(
      (await repo.watchAll(types: {RecordType.lab, RecordType.imaging}).first)
          .length,
      2,
    );
    expect(
      await repo.watchAll(query: 'blood', types: {RecordType.imaging}).first,
      isEmpty,
    );
  });

  test('watchAll sorts newest first', () async {
    await repo.add(rec('old', DateTime(2020, 1, 1)));
    await repo.add(rec('new', DateTime(2024, 1, 1)));
    await repo.add(rec('mid', DateTime(2022, 1, 1)));
    expect((await repo.watchAll().first).map((r) => r.title), [
      'new',
      'mid',
      'old',
    ]);
  });

  test('deleting record cascades attachments rows', () async {
    final id = await repo.add(rec('r', DateTime(2024, 1, 1)));
    await repo.addAttachment(
      AttachmentsCompanion.insert(recordId: id, filePath: '/tmp/a.pdf'),
    );
    expect(await repo.watchAttachments(id).first, hasLength(1));
    await repo.delete(id);
    expect(await repo.get(id), isNull);
    expect(await db.select(db.attachments).get(), isEmpty);
  });

  test('update and deleteAttachment', () async {
    final id = await repo.add(rec('r', DateTime(2024, 1, 1)));
    final r = (await repo.get(id))!;
    await repo.update(r.copyWith(title: 'changed'));
    expect((await repo.get(id))!.title, 'changed');
    final a = await repo.addAttachment(
      AttachmentsCompanion.insert(recordId: id, filePath: '/x'),
    );
    await repo.deleteAttachment(a);
    expect(await repo.watchAttachments(id).first, isEmpty);
  });
}
