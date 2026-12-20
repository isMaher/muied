import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';

/// Current time, overridable in tests.
final homeClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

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

final nextDoseProvider = StreamProvider<NextDose?>((ref) {
  final now = ref.watch(homeClockProvider)();
  return ref
      .watch(medicinesRepositoryProvider)
      .watchActive(now)
      .map((list) => computeNextDose(list, now));
});

final nextAppointmentProvider = StreamProvider<Appointment?>((ref) {
  final now = ref.watch(homeClockProvider)();
  return ref
      .watch(appointmentsRepositoryProvider)
      .watchUpcoming(now)
      .map((l) => l.isEmpty ? null : l.first);
});

final upcomingAppointmentsProvider = StreamProvider<List<Appointment>>((ref) {
  final now = ref.watch(homeClockProvider)();
  return ref
      .watch(appointmentsRepositoryProvider)
      .watchUpcoming(now)
      .map((l) => l.take(2).toList());
});

final recentRecordsProvider = StreamProvider<List<Record>>((ref) => ref
    .watch(recordsRepositoryProvider)
    .watchAll()
    .map((l) => l.take(3).toList()));

final homeProfileProvider = StreamProvider<Profile?>(
    (ref) => ref.watch(profileRepositoryProvider).watch());
