import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/time/now.dart';
import '../../core/time/time_format.dart';
import '../../ui/fit_words.dart';
import '../../ui/tokens.dart';
import '../feedback/star_prompt.dart';
import '../../l10n/l10n.dart';
import '../reminders/refill.dart';
import '../reminders/reminders_sync.dart';
import '../reminders/reminders_widgets.dart' show RemCountdownPill;
import 'home_data.dart';
import '../reminders/data/medicines_repository.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final profile = ref.watch(homeProfileProvider).value;
    final dose = ref.watch(nextDoseProvider).value;
    final doseLogged = ref.watch(nextDoseLogStateProvider);
    final appts = ref.watch(upcomingAppointmentsProvider).value ?? const [];
    final records = ref.watch(recentRecordsProvider).value ?? const [];
    final week = ref.watch(weekAdherenceProvider);
    final now = ref.watch(nowProvider);
    final name = (profile?.name ?? '').trim();

    // The focus item: whichever comes first, dose or appointment.
    final appt = appts.isEmpty ? null : appts.first;
    final doseFirst =
        dose != null && (appt == null || !appt.scheduledAt.isBefore(dose.time));
    final upcomingAfterFocus = [
      if (dose != null && !doseFirst) dose,
      ...appts.skip(doseFirst || appt == null ? 0 : 1),
    ];

    return Scaffold(
      backgroundColor: c.primaryDeep,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeHeaderBand(
              greeting: s.homeGreeting(now.hour),
              name: name.isEmpty ? s.homeFallbackName : name,
              date: DateFormat.MMMMEEEEd(lang).format(now),
              sosLabel: s.homeSos,
              onSos: () => context.go('/more/sos'),
            ),
            Expanded(
              child: _HomeSheet(
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.screen,
                    Space.xxl,
                    Space.screen,
                    Space.x4,
                  ),
                  children: [
                    _SectionTitleRow(
                      title: s.homeNextUp,
                      trailing: _ThinButton(
                        label: s.homeAdd,
                        filled: true,
                        onPressed: () => _showAddSheet(context, s),
                      ),
                    ),
                    const SizedBox(height: Space.m),
                    if (doseFirst)
                      _NextUpCard(
                        key: ValueKey('dose-${dose.medicine.id}-${dose.time}'),
                        icon: Icons.medication_outlined,
                        title: dose.medicine.name,
                        badge: dose.medicine.runningLow
                            ? context.l10n.refillSoon
                            : null,
                        subtitle: [
                          if (dose.medicine.dose.isNotEmpty) dose.medicine.dose,
                          formatTime(context, dose.time),
                        ].join(' · '),
                        big: dose.isDueAt(now)
                            ? s.homeDueLabel(now.difference(dose.time))
                            : s.homeBigCountdown(dose.time.difference(now)),
                        caption: dose.isDueAt(now)
                            ? s.homeDueCaption
                            : s.homeUntilDose,
                        actionLabel: s.homeTaken,
                        doneLabel: s.homeTakenDone,
                        logged: doseLogged,
                        onAction: () async {
                          final at = ref.read(clockProvider)();
                          await ref
                              .read(remindersSyncProvider)
                              .markTaken(dose.medicine.id, dose.time, at);
                          if (context.mounted) {
                            await ref
                                .read(starPromptProvider)
                                .moment(
                                  context,
                                  StarMoment.doseTaken,
                                  at,
                                  scheduled: dose.time,
                                );
                          }
                        },
                        dose: _DoseLogActions(
                          strings: s,
                          onSkip: () {
                            final at = ref.read(clockProvider)();
                            ref.read(starPromptProvider).quiet(at);
                            ref
                                .read(medicinesRepositoryProvider)
                                .markSkipped(dose.medicine.id, dose.time, at);
                          },
                          onUndo: () => ref
                              .read(medicinesRepositoryProvider)
                              .clearDose(dose.medicine.id, dose.time),
                        ),
                      )
                    else if (appt != null)
                      _NextUpCard(
                        icon: Icons.event_outlined,
                        title: appt.title,
                        subtitle: formatDateTime(context, appt.scheduledAt),
                        big: s.homeBigCountdown(
                          appt.scheduledAt.difference(now),
                        ),
                        caption: s.homeUntilAppointment,
                        actionLabel: s.homeOpenAppointment,
                        onAction: () =>
                            context.push('/reminders/appointment/${appt.id}'),
                        navigates: true,
                      )
                    else
                      _QuietEmpty(
                        title: s.homeAllClear,
                        body: s.homeAllClearHint,
                        icon: Icons.check_circle_outline,
                      ),
                    if (week != null) ...[
                      const SizedBox(height: Space.l),
                      _WeekCard(
                        title: s.homeYourWeek,
                        value: week.ratio == null
                            ? '–'
                            : s.historyPercent((week.ratio! * 100).round()),
                        caption: week.ratio == null
                            ? s.homeWeekNoneDue
                            : s.homeWeekTaken(week.taken, week.scheduled),
                        onTap: () => context.push('/history'),
                      ),
                    ],
                    const SizedBox(height: Space.x3),
                    _SectionTitleRow(
                      title: s.homeMyRecords,
                      trailing: _TextLink(
                        label: s.homeShowAll,
                        onPressed: () => context.go('/records'),
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    if (records.isEmpty)
                      _QuietEmpty(
                        title: s.homeAddFirstRecord,
                        body: s.homeRecordsEmpty,
                        icon: Icons.description_outlined,
                        onTap: () => context.push('/records/new'),
                      )
                    else
                      for (var i = 0; i < records.length; i++) ...[
                        if (i > 0) _Hairline(color: c.line),
                        _HomeRow(
                          icon: _recordIcon(records[i].type),
                          title: records[i].title,
                          subtitle: records[i].notes.trim().isEmpty
                              ? records[i].hospital
                              : records[i].notes,
                          meta: DateFormat.yMMMd(lang).format(records[i].date),
                          onTap: () =>
                              context.push('/records/${records[i].id}'),
                        ),
                      ],
                    const SizedBox(height: Space.x3),
                    _SectionTitleRow(
                      title: s.homeMyReminders,
                      trailing: _TextLink(
                        label: s.homeShowAll,
                        onPressed: () => context.go('/reminders'),
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    if (dose == null && appts.isEmpty)
                      _QuietEmpty(
                        title: s.homeAddFirstReminder,
                        body: s.homeRemindersEmpty,
                        icon: Icons.notifications_none,
                        onTap: () => context.go('/reminders'),
                      )
                    else ...[
                      for (var i = 0; i < upcomingAfterFocus.length; i++) ...[
                        if (i > 0) _Hairline(color: c.line),
                        _reminderRow(context, upcomingAfterFocus[i], s, now),
                      ],
                      if (upcomingAfterFocus.isEmpty)
                        _TextLink(
                          label: s.homeViewReminders,
                          onPressed: () => context.go('/reminders'),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reminderRow(
    BuildContext context,
    Object item,
    AppLocalizations s,
    DateTime now,
  ) {
    if (item is NextDose) {
      return _HomeRow(
        icon: Icons.medication_outlined,
        title: item.medicine.name,
        subtitle: [
          if (item.medicine.dose.isNotEmpty) item.medicine.dose,
          formatTime(context, item.time),
        ].join(' · '),
        meta: s.homeCountdown(item.time.difference(now)),
        onTap: () => context.push('/reminders/medicine/${item.medicine.id}'),
      );
    }
    final a = item as Appointment;
    return _HomeRow(
      icon: Icons.event_outlined,
      title: a.title,
      subtitle:
          '${s.homeAppointment} · ${formatDateTime(context, a.scheduledAt)}',
      meta: s.homeCountdown(a.scheduledAt.difference(now)),
      onTap: () => context.push('/reminders/appointment/${a.id}'),
    );
  }
}

IconData _recordIcon(RecordType t) => switch (t) {
  RecordType.visit => Icons.local_hospital_outlined,
  RecordType.lab => Icons.science_outlined,
  RecordType.prescription => Icons.medication_liquid_outlined,
  RecordType.imaging => Icons.image_outlined,
  RecordType.vaccine => Icons.vaccines_outlined,
  RecordType.other => Icons.description_outlined,
};

void _showAddSheet(BuildContext context, AppLocalizations s) {
  final c = MuiedColors.of(context);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    elevation: 0,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.section)),
    ),
    builder: (sheet) => _HomeAddSheet(
      s: s,
      onPick: (route) {
        Navigator.of(sheet).pop();
        // push, so Back (and Save) return to Home.
        context.push(route);
      },
    ),
  );
}

// ---------------------------------------------------------------------------
// Private visual pieces. Later swappable for shared lib/ui components.
// ---------------------------------------------------------------------------

/// Teal band with a faint document-line pattern, greeting, date and SOS pill.
class _HomeHeaderBand extends StatelessWidget {
  const _HomeHeaderBand({
    required this.greeting,
    required this.name,
    required this.date,
    required this.sosLabel,
    required this.onSos,
  });
  final String greeting, name, date, sosLabel;
  final VoidCallback onSos;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    const onBand = Color(0xFFFFFFFF);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _DocumentLinesPainter(
              color: onBand.withValues(alpha: 0.07),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.screen,
            Space.m,
            Space.screen,
            Space.x3 + Space.s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Semantics(
                  container: true,
                  button: true,
                  child: GestureDetector(
                    onTap: onSos,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: Space.m,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.danger,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sosLabel,
                        style: MuiedType.label.copyWith(
                          color: c.onDanger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.l),
              Text(
                greeting,
                style: MuiedType.label.copyWith(
                  color: onBand.withValues(alpha: 0.8),
                ),
              ),
              FitWords(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: MuiedType.display.copyWith(color: onBand),
              ),
              const SizedBox(height: Space.xs),
              Text(
                date,
                style: MuiedType.label.copyWith(
                  color: onBand.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DocumentLinesPainter extends CustomPainter {
  _DocumentLinesPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    // Paper outline bleeding off the top, with lines inside it.
    final w = size.width;
    final left = w * 0.52;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, -20, w * 0.62, size.height * 1.1),
      const Radius.circular(Radii.section),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.28 + i * 0.16);
      final len = (i == 3 ? 0.22 : 0.4) * w;
      canvas.drawLine(Offset(left + 24, y), Offset(left + 24 + len, y), p);
    }
  }

  @override
  bool shouldRepaint(_DocumentLinesPainter old) => old.color != color;
}

/// Overlapping content sheet with a 28 top radius.
class _HomeSheet extends StatelessWidget {
  const _HomeSheet({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.hero),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  const _SectionTitleRow({required this.title, required this.trailing});
  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: MuiedType.headline.copyWith(color: c.ink),
            ),
          ),
        ),
        trailing,
      ],
    );
  }
}

class _ThinButton extends StatelessWidget {
  const _ThinButton({
    required this.label,
    required this.onPressed,
    this.filled = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final fg = filled
        ? (Theme.of(context).brightness == Brightness.dark
              ? c.background
              : Colors.white)
        : c.primary;
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        // 48dp hit area around the 36dp pill.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 36, minWidth: 64),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.l,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled ? c.primary : Colors.transparent,
                border: filled ? null : Border.all(color: c.line),
                borderRadius: BorderRadius.circular(Radii.control),
              ),
              child: Text(
                label,
                style: MuiedType.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: 1,
            child: Text(
              label,
              style: MuiedType.label.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(height: 1, color: color);
}

/// Skip and Undo for a dose card. Undo is offered in a snackbar and next to
/// the done label.
class _DoseLogActions {
  const _DoseLogActions({
    required this.strings,
    required this.onSkip,
    required this.onUndo,
  });
  final AppLocalizations strings;
  final VoidCallback onSkip, onUndo;
}

/// Focus card: large countdown, one main action.
class _NextUpCard extends StatefulWidget {
  const _NextUpCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.big,
    required this.caption,
    required this.actionLabel,
    required this.onAction,
    this.doneLabel,
    this.dose,
    this.navigates = false,
    this.logged = DoseLogState.none,
    this.badge,
  });
  final IconData icon;
  final String title, subtitle, big, caption, actionLabel;

  /// Small chip after the title, such as "Refill soon".
  final String? badge;
  final String? doneLabel;
  final VoidCallback onAction;
  final _DoseLogActions? dose;
  final bool navigates;

  /// Stored log state, so a dose logged before a restart shows as done.
  final DoseLogState logged;

  @override
  State<_NextUpCard> createState() => _NextUpCardState();
}

class _NextUpCardState extends State<_NextUpCard> {
  late DoseLogState _logged = widget.logged;

  @override
  void didUpdateWidget(_NextUpCard old) {
    super.didUpdateWidget(old);
    if (widget.logged != old.logged) _logged = widget.logged;
  }

  void _log(DoseLogState kind) {
    final dose = widget.dose;
    if (kind == DoseLogState.skipped) {
      dose!.onSkip();
    } else {
      widget.onAction();
    }
    if (widget.navigates) return;
    setState(() => _logged = kind);
    if (dose == null) return;
    final s = dose.strings;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            kind == DoseLogState.taken
                ? s.homeDoseTakenSnack
                : s.homeDoseSkippedSnack,
          ),
          action: SnackBarAction(label: s.homeUndo, onPressed: _undo),
        ),
      );
  }

  void _undo() {
    widget.dose?.onUndo();
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _logged = DoseLogState.none);
  }

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final done = _logged != DoseLogState.none;
    final dose = widget.dose;
    return AnimatedContainer(
      duration: Motion.fast,
      curve: Motion.curve,
      padding: const EdgeInsetsDirectional.all(Space.xl),
      decoration: BoxDecoration(
        color: done ? c.surfaceMuted : c.accentSoft,
        borderRadius: BorderRadius.circular(Radii.section),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name, dose, time and countdown are read as one item.
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(widget.icon, size: 20, color: c.primary),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.headline.copyWith(color: c.ink),
                      ),
                    ),
                    if (widget.badge != null) ...[
                      const SizedBox(width: Space.s),
                      RemCountdownPill(
                        widget.badge!,
                        key: const Key('refill-soon'),
                        urgent: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: Space.xs),
                Text(
                  widget.subtitle,
                  style: MuiedType.label.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: Space.l),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.big,
                    style: MuiedType.number.copyWith(
                      fontSize: 44,
                      height: 52 / 44,
                      color: done ? c.inkMuted : c.primaryDeepOnSoft(context),
                    ),
                  ),
                ),
                Text(
                  widget.caption,
                  style: MuiedType.label.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          if (done && widget.doneLabel != null)
            Row(
              children: [
                Icon(
                  _logged == DoseLogState.taken ? Icons.check : Icons.redo,
                  size: 18,
                  color: _logged == DoseLogState.taken ? c.success : c.inkMuted,
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text(
                    _logged == DoseLogState.taken || dose == null
                        ? widget.doneLabel!
                        : dose.strings.homeSkippedDone,
                    style: MuiedType.label.copyWith(
                      color: _logged == DoseLogState.taken
                          ? c.success
                          : c.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (dose != null)
                  _TextLink(label: dose.strings.homeUndo, onPressed: _undo),
              ],
            )
          else
            Row(
              children: [
                _ThinButton(
                  label: widget.actionLabel,
                  filled: true,
                  onPressed: () => _log(DoseLogState.taken),
                ),
                if (dose != null) ...[
                  const SizedBox(width: Space.s),
                  _ThinButton(
                    label: dose.strings.homeSkip,
                    onPressed: () => _log(DoseLogState.skipped),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

extension on MuiedColors {
  Color primaryDeepOnSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? accent : primaryDeep;
}

/// Quiet per-section empty state: one sentence and one tap target.
class _QuietEmpty extends StatelessWidget {
  const _QuietEmpty({
    required this.title,
    required this.body,
    required this.icon,
    this.onTap,
  });
  final String title, body;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      container: true,
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsetsDirectional.all(Space.l),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(Radii.section),
          ),
          child: Row(
            children: [
              Icon(icon, size: 28, color: c.inkMuted),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MuiedType.label.copyWith(
                        color: onTap != null ? c.primary : c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      body,
                      style: MuiedType.caption.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Last 7 days of dose adherence; opens the history page.
class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.title,
    required this.value,
    required this.caption,
    required this.onTap,
  });
  final String title, value, caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        key: const ValueKey('home-week'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsetsDirectional.all(Space.l),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(Radii.section),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MuiedType.label.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      caption,
                      style: MuiedType.caption.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Text(value, style: MuiedType.headline.copyWith(color: c.primary)),
              const SizedBox(width: Space.xs),
              Icon(Icons.chevron_right, size: 20, color: c.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeRow extends StatelessWidget {
  const _HomeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.meta,
    this.onTap,
  });
  final IconData icon;
  final String title, subtitle, meta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      container: true,
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: Space.m),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: c.primary),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.body.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.label.copyWith(color: c.inkMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 104),
                child: Text(
                  meta,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MuiedType.caption.copyWith(color: c.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeAddSheet extends StatelessWidget {
  const _HomeAddSheet({required this.s, required this.onPick});
  final AppLocalizations s;
  final void Function(String route) onPick;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    Widget choice(IconData icon, String title, String hint, String route) =>
        Semantics(
          container: true,
          button: true,
          child: GestureDetector(
            onTap: () => onPick(route),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: Space.m),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      borderRadius: BorderRadius.circular(Radii.control),
                    ),
                    child: Icon(icon, color: c.primary),
                  ),
                  const SizedBox(width: Space.l),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: MuiedType.headline.copyWith(color: c.ink),
                        ),
                        Text(
                          hint,
                          style: MuiedType.label.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.screen,
          Space.m,
          Space.screen,
          Space.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: Space.l),
            choice(
              Icons.description_outlined,
              s.homeAddRecord,
              s.homeAddRecordHint,
              '/records/new',
            ),
            _Hairline(color: c.line),
            choice(
              Icons.medication_outlined,
              s.homeMedicineReminder,
              s.homeMedicineHint,
              '/reminders/medicine/new',
            ),
            _Hairline(color: c.line),
            choice(
              Icons.event_outlined,
              s.homeAppointment,
              s.homeAppointmentHint,
              '/reminders/appointment/new',
            ),
          ],
        ),
      ),
    );
  }
}

extension HomeText on AppLocalizations {
  String homeGreeting(int hour) => hour < 12
      ? homeGreetingMorning
      : (hour < 18 ? homeGreetingAfternoon : homeGreetingEvening);

  /// Big countdown value without a suffix: "2h 13m", "2 days".
  String homeBigCountdown(Duration d) {
    if (d.isNegative) return homeNow;
    if (d.inDays >= 1) return homeBigCountdownDays(d.inDays);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? homeBigCountdownHm(h, m) : homeBigCountdownM(m);
  }

  /// A dose whose time has come: "Due now" in its first minute, then
  /// "Overdue by 12 min".
  String homeDueLabel(Duration late) =>
      late.inMinutes < 1 ? homeDueNow : homeOverdueBy(late.inMinutes);

  /// "2h 13m left" / "in 2 days", Arabic "متبقٍ 2س 13د" / "بعد يومين".
  /// Arabic keeps Western digits, matching the times next to it.
  String homeCountdown(Duration d) {
    if (d.isNegative) return homeNow;
    if (d.inDays >= 1) return homeCountdownDays(d.inDays);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? homeCountdownHm(h, m) : homeCountdownM(m);
  }
}
