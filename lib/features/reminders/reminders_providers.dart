import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/notifications/schedule.dart';
import '../../core/time/now.dart';
import 'data/medicines_repository.dart';
import 'data/appointments_repository.dart';

final medicinesStreamProvider = StreamProvider<List<Medicine>>(
  (ref) => ref.watch(medicinesRepositoryProvider).watchAll(),
);

final appointmentsStreamProvider = StreamProvider<List<Appointment>>(
  (ref) => ref.watch(appointmentsRepositoryProvider).watchAll(),
);

class DoseSlot {
  const DoseSlot(
    this.medicine,
    this.scheduledAt,
    this.takenAt, [
    this.skippedAt,
  ]);
  final Medicine medicine;
  final DateTime scheduledAt;
  final DateTime? takenAt;
  final DateTime? skippedAt;
  bool get taken => takenAt != null;
  bool get skipped => !taken && skippedAt != null;
  bool get logged => taken || skipped;
}

final todayDosesProvider = StreamProvider<List<DoseSlot>>((ref) async* {
  // Keyed on the day, so the list moves to the new day at midnight.
  final now = ref.watch(todayProvider);
  final meds = ref.watch(medicinesStreamProvider).value ?? const <Medicine>[];
  final logsStream = ref
      .watch(medicinesRepositoryProvider)
      .watchDosesForDay(now);
  await for (final logs in logsStream) {
    final slots = <DoseSlot>[];
    for (final m in meds) {
      if (m.scheduleType == ScheduleType.asNeeded) {
        // No slots: each dose logged today shows as its own row.
        for (final l in logs.where((l) => l.medicineId == m.id)) {
          slots.add(DoseSlot(m, l.scheduledAt, l.takenAt, l.skippedAt));
        }
        continue;
      }
      for (final at in dosesOnDay(m, now)) {
        final log = logs
            .where((l) => l.medicineId == m.id && l.scheduledAt == at)
            .firstOrNull;
        slots.add(DoseSlot(m, at, log?.takenAt, log?.skippedAt));
      }
    }
    slots.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    yield slots;
  }
});

enum ReminderFilter { all, medicines, appointments }

class ReminderFilterNotifier extends Notifier<ReminderFilter> {
  @override
  ReminderFilter build() => ReminderFilter.all;

  void set(ReminderFilter f) => state = f;
}

final reminderFilterProvider =
    NotifierProvider<ReminderFilterNotifier, ReminderFilter>(
      ReminderFilterNotifier.new,
    );
