import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';
import '../../core/time/now.dart';
import '../history/adherence.dart';
import '../history/history_providers.dart' show historyRepositoryProvider;
import '../records/data/records_repository.dart';
import '../reminders/data/medicines_repository.dart';
import '../reminders/data/appointments_repository.dart';
import '../profile/data/profile_repository.dart';

class NextDose {
  const NextDose(this.medicine, this.time);
  final Medicine medicine;
  final DateTime time;

  /// True once the dose time has come: the card shows "Due now" or
  /// "Overdue by N min" instead of a countdown.
  bool isDueAt(DateTime now) => !time.isAfter(now);
}

/// Same rule as the reminder scheduler ([dosesOnDay]): only inside
/// start..end and on scheduled days, nothing for inactive or as-needed
/// medicines. Looks at yesterday (for a dose still in its window after
/// midnight), today and tomorrow.
///
/// A future dose is always a candidate (one logged early shows as done). A
/// dose whose time has passed stays a candidate for [doseDueGrace] while it
/// is not logged as taken or skipped. The earliest candidate wins, so an
/// overdue dose is shown before a later one until it is logged.
NextDose? computeNextDose(
  List<Medicine> medicines,
  DateTime now, {
  List<DoseLog> logs = const [],
}) {
  NextDose? best;
  for (final m in medicines) {
    for (var offset = -1; offset < 2; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      for (final t in dosesOnDay(m, day)) {
        if (!t.isAfter(now)) {
          if (!now.isBefore(t.add(doseDueGrace))) continue;
          if (doseLogStateFor(logs, m.id, t) != DoseLogState.none) continue;
        }
        if (best == null || t.isBefore(best.time)) best = NextDose(m, t);
      }
    }
  }
  return best;
}

final _activeMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref
      .watch(medicinesRepositoryProvider)
      .watchActive(ref.watch(todayProvider)),
);

/// Appointments from today on; callers drop the ones already past.
final _appointmentsFromTodayProvider = StreamProvider<List<Appointment>>(
  (ref) => ref
      .watch(appointmentsRepositoryProvider)
      .watchUpcoming(ref.watch(todayProvider)),
);

/// Dose logs from 6 days ago to the end of tomorrow: covers the next dose
/// (today or tomorrow) and the 7-day "Your week" card.
final _homeDoseLogsProvider = StreamProvider<List<DoseLog>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(historyRepositoryProvider)
      .watchLogsBetween(
        DateTime(today.year, today.month, today.day - 6),
        DateTime(today.year, today.month, today.day + 2),
      );
});

/// What is already logged for one dose slot.
enum DoseLogState { none, taken, skipped }

/// The stored log state for [medicineId] at [scheduled].
DoseLogState doseLogStateFor(
  List<DoseLog> logs,
  int medicineId,
  DateTime scheduled,
) {
  for (final l in logs) {
    if (l.medicineId != medicineId ||
        !l.scheduledAt.isAtSameMomentAs(scheduled)) {
      continue;
    }
    if (l.takenAt != null) return DoseLogState.taken;
    if (l.skippedAt != null) return DoseLogState.skipped;
  }
  return DoseLogState.none;
}

/// Recomputed every minute from [nowProvider]; the query only re-runs daily.
/// Waits for the dose logs too, so a dose already logged never flashes up as
/// due.
final nextDoseProvider = Provider<AsyncValue<NextDose?>>((ref) {
  final now = ref.watch(nowProvider);
  final logs = ref.watch(_homeDoseLogsProvider);
  if (logs.isLoading && !logs.hasValue) return const AsyncLoading();
  return ref
      .watch(_activeMedicinesProvider)
      .whenData(
        (list) => computeNextDose(list, now, logs: logs.value ?? const []),
      );
});

/// Logged state of the next dose, read from the database so it survives an
/// app restart.
final nextDoseLogStateProvider = Provider<DoseLogState>((ref) {
  final dose = ref.watch(nextDoseProvider).value;
  final logs = ref.watch(_homeDoseLogsProvider).value;
  if (dose == null || logs == null) return DoseLogState.none;
  return doseLogStateFor(logs, dose.medicine.id, dose.time);
});

final _allMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref.watch(medicinesRepositoryProvider).watchAll(),
);

/// Adherence over the last 7 days, or null while loading or when there are
/// no medicines at all (the card is hidden then).
final weekAdherenceProvider = Provider<AdherenceSummary?>((ref) {
  final meds = ref.watch(_allMedicinesProvider).value;
  final logs = ref.watch(_homeDoseLogsProvider).value;
  if (meds == null || logs == null || meds.isEmpty) return null;
  return adherenceSummary(
    medicines: meds,
    logs: logs,
    now: ref.watch(nowProvider),
    days: 7,
  );
});

List<Appointment> _upcoming(List<Appointment> l, DateTime now) =>
    l.where((a) => !a.scheduledAt.isBefore(now)).toList();

final upcomingAppointmentsProvider = Provider<AsyncValue<List<Appointment>>>((
  ref,
) {
  final now = ref.watch(nowProvider);
  return ref
      .watch(_appointmentsFromTodayProvider)
      .whenData((l) => _upcoming(l, now).take(2).toList());
});

final recentRecordsProvider = StreamProvider<List<Record>>(
  (ref) => ref
      .watch(recordsRepositoryProvider)
      .watchAll()
      .map((l) => l.take(3).toList()),
);

final homeProfileProvider = StreamProvider<Profile?>(
  (ref) => ref.watch(profileRepositoryProvider).watch(),
);
