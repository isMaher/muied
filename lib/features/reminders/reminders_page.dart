import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/notifications/schedule.dart'
    show allWeekdaysMask, parseTimeOfDay, weekdayBit;
import '../../core/time/hijri.dart';
import '../../core/time/now.dart';
import '../../core/time/time_format.dart';
import '../../l10n/l10n.dart';
import '../../ui/fit_words.dart';
import '../../ui/tokens.dart';
import 'countdown.dart';
import 'data/medicines_repository.dart';
import 'refill.dart';
import 'reminders_providers.dart';
import 'reminders_sync.dart';
import 'reminders_text.dart';
import 'reminders_widgets.dart';

/// A dose later than this after its time counts as missed.
const _missedAfter = Duration(minutes: 60);

class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  Future<void> _add(BuildContext context) async {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: c.surface,
      elevation: 0,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Radii.section),
        ),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: Motion.sheet,
        curve: Motion.curve,
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            0,
            Space.screen,
            Space.l,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: Space.l),
                child: Text(
                  s.remindersChooseType,
                  style: MuiedType.headline.copyWith(color: c.ink),
                ),
              ),
              RemSheetChoice(
                icon: Icons.medication_outlined,
                title: s.remindersAddMedicine,
                subtitle: s.remindersAddMedicineHint,
                onTap: () => sheet.pop('medicine'),
              ),
              RemSheetChoice(
                icon: Icons.event_outlined,
                title: s.remindersAddAppointment,
                subtitle: s.remindersAddAppointmentHint,
                onTap: () => sheet.pop('appointment'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice != null && context.mounted) {
      context.push('/reminders/$choice/new');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final filter = ref.watch(reminderFilterProvider);
    final now = ref.watch(nowProvider);
    final meds = ref.watch(medicinesStreamProvider).value ?? const <Medicine>[];
    final appts =
        ref.watch(appointmentsStreamProvider).value ?? const <Appointment>[];
    final doses = ref.watch(todayDosesProvider).value ?? const <DoseSlot>[];

    final showMeds = filter != ReminderFilter.appointments;
    final showAppts = filter != ReminderFilter.medicines;
    final upcoming = appts.where((a) => a.scheduledAt.isAfter(now)).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final past = appts.where((a) => !a.scheduledAt.isAfter(now)).toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    final sortedMeds = [...meds]
      ..sort((a, b) {
        final da = nextDue(a, now), db = nextDue(b, now);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });

    Widget apptTile(Appointment a, {required bool isPast}) => Column(
      children: [
        RemReminderTile(
          icon: Icons.event_outlined,
          title: a.title,
          subtitle: [
            dateWithHijri(
              context,
              ref,
              a.scheduledAt,
              formatDateTime(context, a.scheduledAt),
            ),
            a.hospital,
          ].where((e) => e.isNotEmpty).join(' · '),
          trailing: RemCountdownPill(
            isPast
                ? s.remindersPastAppointment
                : appointmentChip(a, now, s) ?? '',
            muted: isPast,
          ),
          onTap: () => context.push('/reminders/appointment/${a.id}'),
        ),
        const RemDivider(),
      ],
    );

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.screen,
                  Space.xl,
                  Space.screen,
                  Space.xl,
                ),
                children: [
                  // Wraps so large text moves History below the title
                  // instead of breaking the title mid-word.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        header: true,
                        child: FitWords(
                          s.remindersTitle,
                          style: MuiedType.display.copyWith(color: c.ink),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => context.push('/history'),
                        icon: const Icon(Icons.insights_outlined, size: 20),
                        label: Text(context.l10n.historyTitle),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  RemSegmentedFilter(
                    labels: [
                      s.remindersAll,
                      s.remindersMedicines,
                      s.remindersAppointments,
                    ],
                    selected: ReminderFilter.values.indexOf(filter),
                    onChanged: (i) => ref
                        .read(reminderFilterProvider.notifier)
                        .set(ReminderFilter.values[i]),
                  ),
                  if (showMeds) ...[
                    RemSectionHeader(s.remindersToday),
                    if (doses.isEmpty)
                      RemEmptyState(message: s.remindersNoDosesToday)
                    else
                      for (var i = 0; i < doses.length; i++)
                        _DoseRow(
                          slot: doses[i],
                          now: now,
                          first: i == 0,
                          last: i == doses.length - 1,
                        ),
                  ],
                  if (showAppts) ...[
                    RemSectionHeader(s.remindersUpcomingAppointments),
                    if (upcoming.isEmpty && past.isEmpty)
                      RemEmptyState(
                        message: s.remindersNoAppointments,
                        icon: Icons.event_outlined,
                      )
                    else if (upcoming.isEmpty)
                      RemEmptyState(
                        message: s.remindersNoAppointmentsUpcoming,
                        icon: Icons.event_outlined,
                      ),
                    for (final a in upcoming) apptTile(a, isPast: false),
                    for (final a in past) apptTile(a, isPast: true),
                  ],
                  if (showMeds) ...[
                    RemSectionHeader(s.remindersMedicines),
                    if (sortedMeds.isEmpty)
                      RemEmptyState(
                        message: s.remindersNoMedicines,
                        icon: Icons.medication_outlined,
                      ),
                    for (final m in sortedMeds)
                      Column(
                        children: [
                          RemReminderTile(
                            icon: Icons.medication_outlined,
                            title: m.name,
                            subtitle: [
                              if (m.dose.isNotEmpty) m.dose,
                              _scheduleLabel(context, s, m),
                            ].where((e) => e.isNotEmpty).join(' · '),
                            trailing: _medicineTrailing(context, ref, s, m),
                            onTap: () =>
                                context.push('/reminders/medicine/${m.id}'),
                          ),
                          const RemDivider(),
                        ],
                      ),
                  ],
                ],
              ),
            ),
            RemBottomActionBar(
              children: [
                RemButton(
                  label: s.remindersNewReminder,
                  primary: true,
                  onPressed: () => _add(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One row of the Today timeline: time, rail, medicine and dose, status.
class _DoseRow extends ConsumerWidget {
  const _DoseRow({
    required this.slot,
    required this.now,
    required this.first,
    required this.last,
  });
  final DoseSlot slot;
  final DateTime now;
  final bool first, last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final at = slot.scheduledAt;
    final missed = !slot.logged && now.isAfter(at.add(_missedAfter));
    final later = !slot.logged && at.isAfter(now.add(_missedAfter));
    final dot = slot.taken
        ? c.success
        : slot.skipped
        ? c.inkMuted
        : missed
        ? c.danger
        : later
        ? c.line
        : c.primary;
    final repo = ref.read(medicinesRepositoryProvider);
    final id = slot.medicine.id;

    void logged(String message) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: s.remindersUndo,
              onPressed: () => repo.clearDose(id, at),
            ),
          ),
        );
    }

    Widget status;
    if (slot.logged) {
      final color = slot.taken ? c.success : c.inkMuted;
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(slot.taken ? Icons.check : Icons.redo, size: 18, color: color),
          const SizedBox(width: Space.xs),
          Text(
            slot.taken ? s.remindersTakenDone : s.remindersSkipped,
            style: MuiedType.label.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          RemTextAction(
            label: s.remindersUndo,
            onPressed: () => repo.clearDose(id, at),
          ),
        ],
      );
    } else if (later) {
      status = RemCountdownPill(
        durationLeft(at.difference(now), s),
        muted: true,
      );
    } else {
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RemTextAction(
            label: s.remindersSkip,
            onPressed: () {
              repo.markSkipped(id, at, ref.read(clockProvider)());
              logged(s.remindersDoseSkippedSnack);
            },
          ),
          RemTextAction(
            label: s.remindersTaken,
            onPressed: () {
              ref
                  .read(remindersSyncProvider)
                  .markTaken(id, at, ref.read(clockProvider)());
              logged(s.remindersDoseTakenSnack);
            },
          ),
        ],
      );
    }

    final subtitle = [if (slot.medicine.dose.isNotEmpty) slot.medicine.dose]
        .join(' · ');
    // With large text the status moves under the name so the name keeps
    // its width and can wrap.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatTime(context, at),
                  style: MuiedType.number.copyWith(
                    fontSize: 16,
                    color: later ? c.inkMuted : c.ink,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 1,
                    color: first ? Colors.transparent : c.line,
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                Expanded(
                  child: Container(
                    width: 1,
                    color: last ? Colors.transparent : c.line,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    slot.medicine.name,
                    maxLines: stacked ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: MuiedType.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: slot.logged ? c.inkMuted : c.ink,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: stacked ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.label.copyWith(color: c.inkMuted),
                    ),
                  if (missed)
                    Text(
                      s.remindersMissed,
                      style: MuiedType.caption.copyWith(
                        color: c.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (stacked)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: status,
                    ),
                ],
              ),
            ),
          ),
          if (!stacked)
            Align(alignment: AlignmentDirectional.centerEnd, child: status),
        ],
      ),
    );
  }
}

/// A stored "HH:mm" in the device's 12/24-hour style; raw when malformed.
/// "Every 2 days · 08:00 · 20:00", "Sun, Wed · 08:00", "As needed".
String _scheduleLabel(BuildContext context, AppLocalizations s, Medicine m) {
  final times = m.timesOfDay.map((t) => _timeLabel(context, t)).join(' · ');
  final String prefix;
  switch (m.scheduleType) {
    case ScheduleType.daily:
      return times;
    case ScheduleType.asNeeded:
      return s.remindersScheduleType(ScheduleType.asNeeded);
    case ScheduleType.everyNDays:
      prefix = s.remindersEveryNDays(m.intervalDays ?? 1);
    case ScheduleType.everyNHours:
      prefix = s.remindersEveryNHours(m.intervalHours ?? 1);
    case ScheduleType.weekdays:
      final locale = Localizations.localeOf(context).toString();
      final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
      final mask = m.weekdays ?? allWeekdaysMask;
      prefix =
          [
                for (var i = 0; i < 7; i++)
                  DateTime(
                    2024,
                    1,
                    7 + (first + i) % 7,
                  ), // 2024-01-07 is a Sunday
              ]
              .where((d) => mask & weekdayBit(d.weekday) != 0)
              .map(DateFormat.E(locale).format)
              .join(locale.startsWith('ar') ? '، ' : ', ');
  }
  return [prefix, times].where((e) => e.isNotEmpty).join(' · ');
}

/// Paused pill, "Refill soon" chip and the as-needed "Log dose" action.
Widget? _medicineTrailing(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations s,
  Medicine m,
) {
  if (!m.active) return RemCountdownPill(s.remindersInactive, muted: true);
  final low = m.runningLow
      ? RemCountdownPill(
          context.l10n.refillSoon,
          key: Key('refill-soon-${m.id}'),
          urgent: true,
        )
      : null;
  if (m.scheduleType != ScheduleType.asNeeded) return low;
  final log = RemTextAction(
    key: Key('log-dose-${m.id}'),
    label: s.remindersLogDose,
    onPressed: () => _logAsNeeded(context, ref, m),
  );
  if (low == null) return log;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [low, log],
  );
}

/// As-needed medicines have no slots; each log is a taken dose at "now".
Future<void> _logAsNeeded(
  BuildContext context,
  WidgetRef ref,
  Medicine m,
) async {
  final s = context.l10n;
  final repo = ref.read(medicinesRepositoryProvider);
  final t = ref.read(clockProvider)();
  final at = DateTime(t.year, t.month, t.day, t.hour, t.minute);
  await ref.read(remindersSyncProvider).markTaken(m.id, at, t);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(s.remindersDoseLoggedSnack),
        action: SnackBarAction(
          label: s.remindersUndo,
          onPressed: () => repo.clearDose(m.id, at),
        ),
      ),
    );
}

String _timeLabel(BuildContext context, String hhmm) {
  final t = parseTimeOfDay(hhmm);
  if (t == null) return hhmm;
  return formatTimeOfDay(context, TimeOfDay(hour: t.hour, minute: t.minute));
}
