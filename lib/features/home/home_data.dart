import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/time/now.dart';
import '../history/adherence.dart';
import '../history/history_providers.dart' show historyRepositoryProvider;

class NextDose {
  const NextDose(this.medicine, this.time);
  final Medicine medicine;
  final DateTime time;
}

/// Same rule as the reminder scheduler: only future times, only inside
/// start..end, nothing for inactive medicines or an empty times list.
/// Looks at today and tomorrow.
NextDose? computeNextDose(List<Medicine> medicines, DateTime now) {
  NextDose? best;
  for (final m in medicines) {
    if (!m.active || m.timesOfDay.isEmpty) continue;
    final startDay =
        DateTime(m.startDate.year, m.startDate.month, m.startDate.day);
    final endDay = m.endDate == null
        ? null
        : DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
    for (var offset = 0; offset < 2; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      if (day.isBefore(startDay)) continue;
      if (endDay != null && day.isAfter(endDay)) continue;
      for (final hhmm in m.timesOfDay) {
        final parts = hhmm.split(':');
        if (parts.length != 2) continue;
        final h = int.tryParse(parts[0]);
        final min = int.tryParse(parts[1]);
        if (h == null || min == null) continue;
        final t = DateTime(day.year, day.month, day.day, h, min);
        if (!t.isAfter(now)) continue;
        if (best == null || t.isBefore(best.time)) best = NextDose(m, t);
      }
    }
  }
  return best;
}

final _activeMedicinesProvider = StreamProvider<List<Medicine>>((ref) =>
    ref.watch(medicinesRepositoryProvider).watchActive(ref.watch(todayProvider)));

/// Appointments from today on; callers drop the ones already past.
final _appointmentsFromTodayProvider = StreamProvider<List<Appointment>>(
    (ref) => ref
        .watch(appointmentsRepositoryProvider)
        .watchUpcoming(ref.watch(todayProvider)));

/// Dose logs from 6 days ago to the end of tomorrow: covers the next dose
/// (today or tomorrow) and the 7-day "Your week" card.
final _homeDoseLogsProvider = StreamProvider<List<DoseLog>>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(historyRepositoryProvider).watchLogsBetween(
      DateTime(today.year, today.month, today.day - 6),
      DateTime(today.year, today.month, today.day + 2));
});

/// What is already logged for one dose slot.
enum DoseLogState { none, taken, skipped }

/// The stored log state for [medicineId] at [scheduled].
DoseLogState doseLogStateFor(
    List<DoseLog> logs, int medicineId, DateTime scheduled) {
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
final nextDoseProvider = Provider<AsyncValue<NextDose?>>((ref) {
  final now = ref.watch(nowProvider);
  return ref
      .watch(_activeMedicinesProvider)
      .whenData((list) => computeNextDose(list, now));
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
    (ref) => ref.watch(medicinesRepositoryProvider).watchAll());

/// Adherence over the last 7 days, or null while loading or when there are
/// no medicines at all (the card is hidden then).
final weekAdherenceProvider = Provider<AdherenceSummary?>((ref) {
  final meds = ref.watch(_allMedicinesProvider).value;
  final logs = ref.watch(_homeDoseLogsProvider).value;
  if (meds == null || logs == null || meds.isEmpty) return null;
  return adherenceSummary(
      medicines: meds, logs: logs, now: ref.watch(nowProvider), days: 7);
});

List<Appointment> _upcoming(List<Appointment> l, DateTime now) =>
    l.where((a) => !a.scheduledAt.isBefore(now)).toList();

final upcomingAppointmentsProvider =
    Provider<AsyncValue<List<Appointment>>>((ref) {
  final now = ref.watch(nowProvider);
  return ref
      .watch(_appointmentsFromTodayProvider)
      .whenData((l) => _upcoming(l, now).take(2).toList());
});

final recentRecordsProvider = StreamProvider<List<Record>>((ref) => ref
    .watch(recordsRepositoryProvider)
    .watchAll()
    .map((l) => l.take(3).toList()));

final homeProfileProvider = StreamProvider<Profile?>(
    (ref) => ref.watch(profileRepositoryProvider).watch());
