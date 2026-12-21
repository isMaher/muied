import '../db/database.dart';
import '../models/enums.dart';

const _maxPerMedicine = 100;
const _maxPerAppointment = 10;

// Notification ids must fit in a signed 32-bit int (Android). The ranges
// are disjoint:
//   [0, 1_000_000)               unused (old builds, see below)
//   [1_000_000, 20_000_000)      snoozes: one per medicine
//   [20_000_000, 100_000_000)    follow-ups: medicine x time-of-day slot
//   [100_000_000, 1_000_000_000) appointments
//   [1_000_000_000, 2^31)        medicines
// Old builds used 100000 + ... and 200000 + ..., which overlapped once a
// medicine id reached 1000; resync cancels every pending id it did not plan
// (live snoozes aside), so those old ids are cleared on the first run.
const _medicineBase = 1000000000;
const _appointmentBase = 100000000;
const _snoozeBase = 1000000;
const _followUpBase = 20000000;

/// Follow-ups per medicine: one per time of day, for its first 8 times.
const maxFollowUpsPerMedicine = 8;

/// Largest medicine id whose notification ids still fit in int32.
const maxMedicineIdForNotifications =
    (2147483647 - _medicineBase - (_maxPerMedicine - 1)) ~/ _maxPerMedicine;

/// Largest appointment id whose ids stay below the medicine range.
const maxAppointmentIdForNotifications =
    (_medicineBase - _appointmentBase) ~/ _maxPerAppointment - 1;

int medicineNotificationId(int medicineId, int index) =>
    _medicineBase +
    medicineId * _maxPerMedicine +
    index.clamp(0, _maxPerMedicine - 1);

/// Largest medicine id that still gets follow-ups (ids stay below the
/// appointment range).
const maxMedicineIdForFollowUps =
    (_appointmentBase - _followUpBase) ~/ maxFollowUpsPerMedicine - 1;

/// Id of the snoozed reminder of [medicineId]. One per medicine: snoozing
/// again replaces it. Every medicine id up to
/// [maxMedicineIdForNotifications] stays below the follow-up range.
int snoozeNotificationId(int medicineId) => _snoozeBase + medicineId;

bool isSnoozeNotificationId(int id) => id >= _snoozeBase && id < _followUpBase;

/// Id of the follow-up for the [slot]-th time of day (sorted) of a medicine.
int followUpNotificationId(int medicineId, int slot) =>
    _followUpBase +
    medicineId * maxFollowUpsPerMedicine +
    slot.clamp(0, maxFollowUpsPerMedicine - 1);

bool isFollowUpNotificationId(int id) =>
    id >= _followUpBase && id < _appointmentBase;

/// Delay of the "Snooze" action.
const snoozeDelay = Duration(minutes: 10);

/// A dose not confirmed this long after its time gets one follow-up.
const followUpDelay = Duration(minutes: 30);

/// How long an unlogged dose stays "the next dose" after its time, on the
/// home screen card and the home-screen widget. A fixed window: within it
/// the earliest unlogged dose is shown as due or overdue (with Taken and
/// Skip); logging it, or the window running out, moves on to the next one.
const doseDueGrace = Duration(minutes: 60);

/// Follow-ups are planned only this far ahead, to spare the iOS budget.
const followUpHorizon = Duration(hours: 24);

int appointmentNotificationId(int appointmentId, int index) =>
    _appointmentBase +
    appointmentId * _maxPerAppointment +
    index.clamp(0, _maxPerAppointment - 1);

/// Parses "HH:mm"; null when malformed.
({int hour, int minute})? parseTimeOfDay(String s) {
  final parts = s.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return (hour: h, minute: m);
}

/// Future dose times for the next [days] days (today included), sorted, at
/// most [_maxPerMedicine]. Follows [dosesOnDay], so it is empty for inactive,
/// ended and as-needed medicines.
List<DateTime> nextDoseTimes(Medicine m, DateTime now, {int days = 7}) {
  final out = <DateTime>[];
  for (var d = 0; d < days && out.length < _maxPerMedicine; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    out.addAll(dosesOnDay(m, day).where((at) => at.isAfter(now)));
  }
  return out.take(_maxPerMedicine).toList();
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _hhmm(({int hour, int minute}) t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const dosePayloadPrefix = 'dose|';

/// Payload of a one-off dose notification: the exact scheduled instant.
String dosePayload(int medicineId, DateTime scheduled) =>
    '$dosePayloadPrefix$medicineId|${scheduled.millisecondsSinceEpoch}';

/// Payload of a daily repeating dose notification: only the time of day, as
/// the same notification fires every day.
String dailyDosePayload(int medicineId, ({int hour, int minute}) time) =>
    '$dosePayloadPrefix$medicineId|${_hhmm(time)}';

/// Parses either payload form. For a daily payload the dose is the latest
/// occurrence of its time of day at or before [now] (default: the clock).
({int medicineId, DateTime scheduled})? parseDosePayload(
  String? payload, {
  DateTime? now,
}) {
  if (payload == null || !payload.startsWith(dosePayloadPrefix)) return null;
  final p = payload.split('|');
  if (p.length != 3) return null;
  final id = int.tryParse(p[1]);
  if (id == null) return null;
  if (p[2].contains(':')) {
    final t = parseTimeOfDay(p[2]);
    if (t == null) return null;
    final n = now ?? DateTime.now();
    var at = DateTime(n.year, n.month, n.day, t.hour, t.minute);
    if (at.isAfter(n)) {
      at = DateTime(n.year, n.month, n.day - 1, t.hour, t.minute);
    }
    return (medicineId: id, scheduled: at);
  }
  final ms = int.tryParse(p[2]);
  if (ms == null) return null;
  return (medicineId: id, scheduled: DateTime.fromMillisecondsSinceEpoch(ms));
}

/// Pending-notification budgets. iOS keeps only 64 pending local
/// notifications per app; Android caps an app at 500 alarms.
const iosReminderBudget = 60;
const androidReminderBudget = 400;

/// How far ahead one-off doses are planned for courses with an end date.
const oneOffHorizonDays = 30;

/// One notification to hand to the OS.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.payload,
    this.daily = false,
    this.followUp = false,
    this.medicine,
    this.appointment,
  });

  final int id;

  /// First (or only) time it fires.
  final DateTime at;
  final String payload;

  /// Repeats every day at the time of [at].
  final bool daily;

  /// The one reminder sent [followUpDelay] after an unconfirmed dose.
  final bool followUp;
  final Medicine? medicine;
  final Appointment? appointment;
}

/// True when [m] should use daily repeating notifications: a plain daily
/// schedule with no end date that has already started (an iOS daily trigger
/// ignores start dates). Every other schedule gets one-offs.
bool repeatsDaily(Medicine m, DateTime now) =>
    m.active &&
    m.scheduleType == ScheduleType.daily &&
    m.endDate == null &&
    !_day(m.startDate).isAfter(_day(now));

/// Everything to schedule, within [budget] pending notifications.
///
/// Open-ended daily medicines get one daily repeating notification per time
/// of day, so they keep firing if the app is never opened again. Appointments
/// and courses with an end date get one-offs; one-offs fill what is left of
/// the budget, earliest first, up to [horizonDays] ahead. Each resync (start,
/// resume, save, dose logged) tops them up again.
///
/// Each dose not yet logged ([isLogged] false) also gets one follow-up
/// [followUpDelay] after it, within the next [followUpHorizon]. Follow-ups
/// are one-offs and share the budget with the other one-offs.
List<PlannedReminder> planReminders({
  required List<Medicine> medicines,
  required List<Appointment> appointments,
  required DateTime now,
  required int budget,
  int horizonDays = oneOffHorizonDays,
  bool Function(int medicineId, DateTime scheduled)? isLogged,
}) {
  final fixed = <PlannedReminder>[];
  final oneOffs = <({Medicine m, DateTime at})>[];
  final followUps = <PlannedReminder>[];
  for (final m in medicines) {
    if (!m.active) continue;
    for (final f in followUpSlots(m, now)) {
      if (isLogged?.call(m.id, f.scheduled) ?? false) continue;
      followUps.add(
        PlannedReminder(
          id: followUpNotificationId(m.id, f.slot),
          at: f.scheduled.add(followUpDelay),
          payload: dosePayload(m.id, f.scheduled),
          followUp: true,
          medicine: m,
        ),
      );
    }
    if (repeatsDaily(m, now)) {
      final times = scheduleTimesOfDay(m);
      for (var i = 0; i < times.length && i < _maxPerMedicine; i++) {
        final t = times[i];
        var at = DateTime(now.year, now.month, now.day, t.hour, t.minute);
        if (!at.isAfter(now)) {
          at = DateTime(now.year, now.month, now.day + 1, t.hour, t.minute);
        }
        fixed.add(
          PlannedReminder(
            id: medicineNotificationId(m.id, i),
            at: at,
            payload: dailyDosePayload(m.id, t),
            daily: true,
            medicine: m,
          ),
        );
      }
    } else {
      for (final at in nextDoseTimes(m, now, days: horizonDays)) {
        oneOffs.add((m: m, at: at));
      }
    }
  }
  for (final a in appointments) {
    final alerts = appointmentAlerts(a, now);
    for (var i = 0; i < alerts.length; i++) {
      fixed.add(
        PlannedReminder(
          id: appointmentNotificationId(a.id, i),
          at: alerts[i],
          payload: 'appointment|${a.id}',
          appointment: a,
        ),
      );
    }
  }
  if (fixed.length > budget) {
    fixed.sort((a, b) => a.at.compareTo(b.at));
    return fixed.take(budget).toList();
  }
  oneOffs.sort((a, b) => a.at.compareTo(b.at));
  final index = <int, int>{};
  final doses = [
    for (final o in oneOffs)
      PlannedReminder(
        id: medicineNotificationId(
          o.m.id,
          index.update(o.m.id, (v) => v + 1, ifAbsent: () => 0),
        ),
        at: o.at,
        payload: dosePayload(o.m.id, o.at),
        medicine: o.m,
      ),
  ];
  final rest = [...doses, ...followUps]..sort((a, b) => a.at.compareTo(b.at));
  return [...fixed, ...rest.take(budget - fixed.length)];
}

/// Dose times of [m] whose follow-up falls in (now, now + followUpHorizon],
/// with the index of their time of day among the sorted distinct times.
/// Times after the first [maxFollowUpsPerMedicine] get no follow-up.
List<({int slot, DateTime scheduled})> followUpSlots(Medicine m, DateTime now) {
  if (!m.active || m.id > maxMedicineIdForFollowUps) return const [];
  final times = {...m.timesOfDay.map(parseTimeOfDay).nonNulls}.toList()
    ..sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute));
  final slotOf = <int, int>{
    for (var i = 0; i < times.length && i < maxFollowUpsPerMedicine; i++)
      times[i].hour * 60 + times[i].minute: i,
  };
  final until = now.add(followUpHorizon);
  final out = <({int slot, DateTime scheduled})>[];
  final seen = <int>{};
  for (var d = -1; d <= 1; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    for (final at in dosesOnDay(m, day)) {
      final slot = slotOf[at.hour * 60 + at.minute];
      if (slot == null) continue;
      final fire = at.add(followUpDelay);
      if (!fire.isAfter(now) || fire.isAfter(until)) continue;
      // A 24 h window holds each time of day once; this guards duplicates.
      if (!seen.add(slot)) continue;
      out.add((slot: slot, scheduled: at));
    }
  }
  return out;
}

/// Alerts at (time - remindBefore) and (time - 1 day); only future ones.
List<DateTime> appointmentAlerts(Appointment a, DateTime now) {
  final at = a.scheduledAt;
  final candidates = <DateTime>[
    if (a.remindBeforeMinutes > 0)
      at.subtract(Duration(minutes: a.remindBeforeMinutes)),
    at.subtract(const Duration(days: 1)),
  ];
  final out = <DateTime>{...candidates.where((t) => t.isAfter(now))}.toList()
    ..sort();
  return out;
}

/// All dose times of [m] on the calendar day of [day] (past ones included),
/// respecting the active flag, start/end dates and the schedule type.
///
/// The single source of truth for "which doses are due when": notifications,
/// Home, Reminders and History all read it.
List<DateTime> dosesOnDay(Medicine m, DateTime day) {
  if (!m.active) return const [];
  final d0 = DateTime(day.year, day.month, day.day);
  final start = DateTime(m.startDate.year, m.startDate.month, m.startDate.day);
  if (d0.isBefore(start)) return const [];
  if (m.endDate != null) {
    final end = DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
    if (d0.isAfter(end)) return const [];
  }
  if (!isScheduledOn(m, d0)) return const [];
  // A set: in a DST gap two times can land on the same instant.
  final out = {
    for (final t in scheduleTimesOfDay(m))
      DateTime(d0.year, d0.month, d0.day, t.hour, t.minute),
  }.toList()..sort();
  return out;
}

/// Whether [m]'s schedule has doses on calendar day [day]. Ignores the
/// active flag and start/end dates; [dosesOnDay] checks those.
bool isScheduledOn(Medicine m, DateTime day) {
  switch (m.scheduleType) {
    case ScheduleType.daily:
    case ScheduleType.everyNHours:
      return true;
    case ScheduleType.asNeeded:
      return false;
    case ScheduleType.everyNDays:
      final n = m.intervalDays ?? 1;
      if (n <= 1) return true;
      final diff = calendarDaysBetween(m.startDate, day);
      return diff >= 0 && diff % n == 0;
    case ScheduleType.weekdays:
      final mask = m.weekdays;
      if (mask == null) return true;
      return mask & weekdayBit(day.weekday) != 0;
  }
}

/// Whole calendar days from [a] to [b], unaffected by DST (a local day can
/// last 23 or 25 hours, so a Duration would be off by one).
int calendarDaysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Bit of [weekday] (DateTime.monday = 1 .. DateTime.sunday = 7) in the
/// weekdays mask: Monday is bit 0.
int weekdayBit(int weekday) => 1 << (weekday - 1);

/// Mask with every day of the week set.
const allWeekdaysMask = 0x7f;

/// Times of day a dose is due, on the days [m] is scheduled, sorted.
List<({int hour, int minute})> scheduleTimesOfDay(Medicine m) {
  if (m.scheduleType == ScheduleType.asNeeded) return const [];
  final List<String> raw;
  if (m.scheduleType == ScheduleType.everyNHours &&
      m.intervalHours != null &&
      m.hoursFrom != null &&
      m.hoursUntil != null) {
    raw = hourlyTimes(m.hoursFrom!, m.hoursUntil!, m.intervalHours!);
  } else {
    raw = m.timesOfDay;
  }
  final times = {...raw.map(parseTimeOfDay).nonNulls}.toList()
    ..sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute));
  return times;
}

/// "HH:mm" times every [hours] hours from [from] up to and including
/// [until], within one day. Empty when either time is malformed, [hours] is
/// below 1, or [until] is before [from].
List<String> hourlyTimes(String from, String until, int hours) {
  final a = parseTimeOfDay(from);
  final b = parseTimeOfDay(until);
  if (a == null || b == null || hours < 1) return const [];
  final last = b.hour * 60 + b.minute;
  final out = <String>[];
  for (var t = a.hour * 60 + a.minute; t <= last; t += hours * 60) {
    out.add(_hhmm((hour: t ~/ 60, minute: t % 60)));
  }
  return out;
}

/// True when [at] is set and strictly after [now].
bool isFutureAppointment(DateTime? at, DateTime now) =>
    at != null && at.isAfter(now);
