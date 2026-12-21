import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/time/now.dart';
import 'package:mouid/features/home/home_data.dart';
import 'package:mouid/features/reminders/reminders_providers.dart';

/// Waits until [provider] holds a value that passes [test].
Future<T> until<T>(
  ProviderContainer c,
  ProviderListenable<AsyncValue<T>> provider,
  bool Function(T) test,
) async {
  for (var i = 0; i < 100; i++) {
    final v = c.read(provider);
    if (v.hasValue && test(v.requireValue)) return v.requireValue;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('value never matched: ${c.read(provider)}');
}

void main() {
  test('untilNextMinute lands on the next minute boundary', () {
    expect(
      untilNextMinute(DateTime(2024, 6, 15, 23, 59, 30)),
      const Duration(seconds: 30),
    );
    expect(
      untilNextMinute(DateTime(2024, 6, 15, 8)),
      const Duration(minutes: 1),
    );
  });

  testWidgets('NowTicker ticks each minute, across midnight, and on resume', (
    tester,
  ) async {
    var clock = DateTime(2024, 6, 15, 23, 58, 30);
    late WidgetRef seen;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(() => clock)],
        child: NowTicker(
          child: Consumer(
            builder: (context, ref, _) {
              seen = ref;
              final n = ref.watch(nowProvider);
              return Text(
                '${n.day} ${n.hour}:${n.minute}',
                textDirection: TextDirection.ltr,
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('15 23:58'), findsOneWidget);

    // Fake time only: the ticker's timer fires inside the test zone.
    clock = DateTime(2024, 6, 15, 23, 59);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('15 23:59'), findsOneWidget);

    clock = DateTime(2024, 6, 16);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('16 0:0'), findsOneWidget);
    expect(seen.read(todayProvider), DateTime(2024, 6, 16));

    // Back from the background after a while: refreshed at once.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock = DateTime(2024, 6, 16, 7, 42, 10);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('16 7:42'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  group('providers follow nowProvider', () {
    late AppDatabase db;
    late DateTime clock;
    late ProviderContainer c;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      clock = DateTime(2024, 6, 15, 7, 59);
      c = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => clock),
        ],
      );
    });
    tearDown(() async {
      c.dispose();
      await db.close();
    });

    test('next dose moves on when its grace window ends', () async {
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'm',
              timesOfDay: ['08:00', '20:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
      final sub = c.listen(nextDoseProvider, (_, _) {});
      addTearDown(sub.close);
      await until<NextDose?>(
        c,
        nextDoseProvider,
        (d) => d?.time == DateTime(2024, 6, 15, 8),
      );

      // Unlogged, it stays due for the grace window, then moves on.
      clock = DateTime(2024, 6, 15, 8, 1);
      c.read(nowProvider.notifier).refresh();
      await until<NextDose?>(
        c,
        nextDoseProvider,
        (d) => d?.time == DateTime(2024, 6, 15, 8),
      );
      clock = DateTime(2024, 6, 15, 9);
      c.read(nowProvider.notifier).refresh();
      await until<NextDose?>(
        c,
        nextDoseProvider,
        (d) => d?.time == DateTime(2024, 6, 15, 20),
      );
    });

    test('upcoming appointments drop the one that just passed', () async {
      await db
          .into(db.appointments)
          .insert(
            AppointmentsCompanion.insert(
              title: 'a',
              scheduledAt: DateTime(2024, 6, 15, 8),
            ),
          );
      final sub = c.listen(upcomingAppointmentsProvider, (_, _) {});
      addTearDown(sub.close);
      await until<List<Appointment>>(
        c,
        upcomingAppointmentsProvider,
        (l) => l.length == 1,
      );

      clock = DateTime(2024, 6, 15, 8, 1);
      c.read(nowProvider.notifier).refresh();
      await until<List<Appointment>>(
        c,
        upcomingAppointmentsProvider,
        (l) => l.isEmpty,
      );
    });

    test('today doses switch to the new day at midnight', () async {
      clock = DateTime(2024, 6, 15, 23, 59);
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'm',
              timesOfDay: ['08:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          );
      final subs = [
        c.listen(medicinesStreamProvider, (_, _) {}),
        c.listen(todayDosesProvider, (_, _) {}),
      ];
      addTearDown(() {
        for (final s in subs) {
          s.close();
        }
      });
      await until<List<DoseSlot>>(
        c,
        todayDosesProvider,
        (l) => l.length == 1 && l.single.scheduledAt.day == 15,
      );

      clock = DateTime(2024, 6, 16, 0, 0);
      c.read(nowProvider.notifier).refresh();
      await until<List<DoseSlot>>(
        c,
        todayDosesProvider,
        (l) => l.length == 1 && l.single.scheduledAt.day == 16,
      );
    });
  });
}
