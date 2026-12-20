import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/features/reminders/data/medicines_repository.dart';

void main() {
  late AppDatabase db;
  late MedicinesRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = MedicinesRepository(db);
  });
  tearDown(() => db.close());

  MedicinesCompanion med(
    String name, {
    DateTime? end,
    bool active = true,
    List<String>? times,
  }) => MedicinesCompanion.insert(
    name: name,
    timesOfDay: times ?? ['08:00'],
    startDate: DateTime(2024, 1, 1),
    endDate: Value(end),
    active: Value(active),
  );

  test(
    'watchActive excludes medicines whose endDate < today and inactive ones',
    () async {
      final now = DateTime(2024, 6, 15, 12);
      await repo.add(med('open'));
      await repo.add(med('future end', end: DateTime(2024, 7, 1)));
      await repo.add(med('ends today', end: DateTime(2024, 6, 15)));
      await repo.add(med('ended', end: DateTime(2024, 6, 14)));
      await repo.add(med('inactive', active: false));
      final names = (await repo.watchActive(now).first).map((m) => m.name);
      expect(names, unorderedEquals(['open', 'future end', 'ends today']));
      expect((await repo.watchAll().first).length, 5);
    },
  );

  test('timesOfDay round-trips ["08:00","20:30"]', () async {
    final id = await repo.add(med('m', times: ['08:00', '20:30']));
    final m = (await repo.watchAll().first).singleWhere((m) => m.id == id);
    expect(m.timesOfDay, ['08:00', '20:30']);
  });

  test('logDose and watchDosesForDay', () async {
    final id = await repo.add(med('m'));
    await repo.logDose(
      id,
      DateTime(2024, 6, 15, 8),
      takenAt: DateTime(2024, 6, 15, 8, 5),
    );
    await repo.logDose(id, DateTime(2024, 6, 16, 8));
    final logs = await repo.watchDosesForDay(DateTime(2024, 6, 15, 23)).first;
    expect(logs, hasLength(1));
    expect(logs.single.takenAt, isNotNull);
  });

  test('update and delete', () async {
    final id = await repo.add(med('m'));
    final m = (await repo.watchAll().first).single;
    await repo.update(m.copyWith(name: 'n'));
    expect((await repo.watchAll().first).single.name, 'n');
    await repo.delete(id);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('markTaken twice leaves one row', () async {
    final id = await repo.add(med('m'));
    final at = DateTime(2024, 6, 15, 8);
    await repo.markTaken(id, at, DateTime(2024, 6, 15, 8, 5));
    await repo.markTaken(id, at, DateTime(2024, 6, 15, 8, 9));
    final logs = await repo.watchDosesForDay(at).first;
    expect(logs, hasLength(1));
    expect(logs.single.takenAt, DateTime(2024, 6, 15, 8, 9));
  });

  test('markTaken after untaken log updates same row', () async {
    final id = await repo.add(med('m'));
    final at = DateTime(2024, 6, 15, 8);
    await repo.logDose(id, at);
    await repo.markTaken(id, at, DateTime(2024, 6, 15, 8, 5));
    final logs = await repo.watchDosesForDay(at).first;
    expect(logs, hasLength(1));
    expect(logs.single.takenAt, isNotNull);
  });

  test('skip, then taken, replace each other on one row', () async {
    final id = await repo.add(med('m'));
    final at = DateTime(2024, 6, 15, 8);
    await repo.markSkipped(id, at, DateTime(2024, 6, 15, 8, 2));
    var log = (await repo.watchDosesForDay(at).first).single;
    expect(log.skippedAt, DateTime(2024, 6, 15, 8, 2));
    expect(log.takenAt, isNull);
    await repo.markTaken(id, at, DateTime(2024, 6, 15, 8, 5));
    log = (await repo.watchDosesForDay(at).first).single;
    expect(log.takenAt, DateTime(2024, 6, 15, 8, 5));
    expect(log.skippedAt, isNull);
  });

  test('clearDose undoes only that dose', () async {
    final id = await repo.add(med('m', times: ['08:00', '20:00']));
    final morning = DateTime(2024, 6, 15, 8);
    final evening = DateTime(2024, 6, 15, 20);
    await repo.markTaken(id, morning, morning);
    await repo.markTaken(id, evening, evening);
    await repo.clearDose(id, morning);
    final logs = await repo.watchDosesForDay(morning).first;
    expect(logs.single.scheduledAt, evening);
  });
}
