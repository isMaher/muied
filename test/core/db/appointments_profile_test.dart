import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/profile/data/profile_repository.dart';
import 'package:mouid/features/reminders/data/appointments_repository.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('watchUpcoming excludes past appointments', () async {
    final repo = AppointmentsRepository(db);
    final now = DateTime(2024, 6, 15, 12);
    await repo.add(
      AppointmentsCompanion.insert(
        title: 'past',
        scheduledAt: DateTime(2024, 6, 15, 11),
      ),
    );
    await repo.add(
      AppointmentsCompanion.insert(
        title: 'later',
        scheduledAt: DateTime(2024, 6, 20),
      ),
    );
    final soon = await repo.add(
      AppointmentsCompanion.insert(
        title: 'soon',
        scheduledAt: DateTime(2024, 6, 16),
      ),
    );
    expect((await repo.watchUpcoming(now).first).map((a) => a.title), [
      'soon',
      'later',
    ]);
    expect((await repo.watchAll().first), hasLength(3));
    final a = (await repo.get(soon))!;
    expect(a.remindBeforeMinutes, 60);
    await repo.update(a.copyWith(title: 'x'));
    expect((await repo.get(soon))!.title, 'x');
    await repo.delete(soon);
    expect(await repo.get(soon), isNull);
  });

  test('profile save then watch returns saved values', () async {
    final repo = ProfileRepository(db);
    expect(await repo.watch().first, isNull);
    await repo.save(
      ProfilesCompanion(
        name: const Value('Salma'),
        bloodType: const Value(BloodType.oPos),
        allergies: const Value('penicillin'),
      ),
    );
    var p = (await repo.watch().first)!;
    expect(p.id, 1);
    expect(p.name, 'Salma');
    expect(p.bloodType, BloodType.oPos);
    await repo.save(const ProfilesCompanion(name: Value('Sara')));
    p = (await repo.watch().first)!;
    expect(p.name, 'Sara');
    expect(p.allergies, 'penicillin');
    expect(await db.select(db.profiles).get(), hasLength(1));
  });
}
