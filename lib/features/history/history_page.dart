import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../ui/ui.dart';
import '../caregiver/caregiver_share.dart';
import 'adherence.dart';
import 'history_providers.dart';
import '../../l10n/l10n.dart';

/// Adherence history: overall % and a day strip per medicine for the last
/// 7, 30 or 90 days. Everything stays on the device.
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = context.colors;
    final range = ref.watch(historyRangeProvider);
    final summary = ref.watch(historySummaryProvider);

    final content = switch (summary) {
      AsyncData(:final value) when value.isEmpty => [
        EmptyState(art: EmptyArt.reminders, message: s.historyEmpty),
      ],
      AsyncData(:final value) => [
        _OverallCard(summary: value, range: range),
        SectionHeader(title: s.historyMedicines, padding: _headerPadding),
        for (final m in value.medicines) _MedicineCard(row: m),
        const SizedBox(height: Space.m),
        const _Legend(),
      ],
      AsyncError() => [
        Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Text(
            s.historyLoadError,
            textAlign: TextAlign.center,
            style: MuiedType.body.copyWith(color: c.inkMuted),
          ),
        ),
      ],
      _ => [
        const Padding(
          padding: EdgeInsets.all(Space.x3),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    };

    return MuiedScaffold(
      title: s.historyTitle,
      actions: const [CaregiverShareButton()],
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.screen,
          Space.xl,
          Space.screen,
          Space.x3,
        ),
        children: [
          SegmentedFilter<HistoryRange>(
            segments: [
              for (final r in HistoryRange.values)
                FilterSegment(value: r, label: s.historyDays(r.days)),
            ],
            selected: range,
            onChanged: ref.read(historyRangeProvider.notifier).set,
          ),
          const SizedBox(height: Space.l),
          ...content,
        ],
      ),
    );
  }
}

const _headerPadding = EdgeInsetsDirectional.fromSTEB(0, Space.xl, 0, Space.xs);

int _pct(double? r) => ((r ?? 0) * 100).round();

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.m),
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.section),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}

class _OverallCard extends StatelessWidget {
  const _OverallCard({required this.summary, required this.range});

  final AdherenceSummary summary;
  final HistoryRange range;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = context.colors;
    final title = range == HistoryRange.week
        ? s.historyYourWeek
        : s.historyLastDays(range.days);
    final pct = _pct(summary.ratio);
    final detail = s.historyTakenOf(summary.taken, summary.scheduled);
    return _Card(
      child: Semantics(
        container: true,
        label: '$title: ${s.historyPercent(pct)}, $detail',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: MuiedType.label.copyWith(color: c.inkMuted)),
              const SizedBox(height: Space.xs),
              Text(
                s.historyPercent(pct),
                style: MuiedType.display.tabular.copyWith(color: c.ink),
              ),
              const SizedBox(height: Space.s),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: summary.ratio ?? 0,
                  minHeight: 8,
                  color: c.primary,
                  backgroundColor: c.surfaceMuted,
                ),
              ),
              const SizedBox(height: Space.s),
              Text(detail, style: MuiedType.label.copyWith(color: c.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.row});

  final MedicineAdherence row;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = context.colors;
    final m = row.medicine;
    final pct = s.historyPercent(_pct(row.ratio));
    final detail = s.historyTakenOf(row.taken, row.scheduled);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            label: '${m.name}: $pct, $detail',
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MuiedType.body.strong.copyWith(color: c.ink),
                        ),
                        Text(
                          [if (m.dose.isNotEmpty) m.dose, detail].join(' · '),
                          style: MuiedType.label.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Text(
                    pct,
                    style: MuiedType.headline.tabular.copyWith(color: c.ink),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          _DayStrip(days: row.days),
        ],
      ),
    );
  }
}

/// One cell per day, oldest first (start side). A week shows weekday
/// initials; longer ranges wrap into rows.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.days});

  final List<DayAdherence> days;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = context.colors;
    final locale = Localizations.localeOf(context).toString();
    final labelFmt = DateFormat('EEE d MMM', locale);
    final weekdayFmt = DateFormat.E(locale);
    final week = days.length <= 7;
    final cols = week ? days.length : (days.length <= 30 ? 10 : 15);
    const gap = 4.0;

    Widget cell(DayAdherence d, double size) => Semantics(
      container: true,
      label:
          '${labelFmt.format(d.day)}: ${s.historyStatus(d.status, d.taken, d.scheduled)}',
      child: _DayCell(status: d.status, size: size),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final size = ((box.maxWidth - gap * (cols - 1)) / cols).clamp(
          8.0,
          36.0,
        );
        if (week) {
          return Row(
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            weekdayFmt.format(d.day),
                            maxLines: 1,
                            style: MuiedType.caption.copyWith(
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      cell(d, size),
                    ],
                  ),
                ),
            ],
          );
        }
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final d in days) cell(d, size)],
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.status, required this.size});

  final DayStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, border) = switch (status) {
      DayStatus.taken => (c.primary, c.primary),
      DayStatus.partial => (c.primary.withValues(alpha: 0.4), c.primary),
      DayStatus.missed => (c.dangerSoft, c.danger),
      DayStatus.upcoming => (Colors.transparent, c.line),
      DayStatus.none => (c.surfaceMuted, c.surfaceMuted),
    };
    // A mark as well as the color, so taken and missed differ without
    // color vision.
    final mark = switch (status) {
      DayStatus.taken => (Icons.check, c.onPrimary),
      DayStatus.missed => (Icons.close, c.danger),
      _ => null,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(size / 4),
        border: Border.all(color: border, width: 1.5),
      ),
      child: mark == null || size < 14
          ? null
          : Icon(mark.$1, size: size * 0.6, color: mark.$2),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = context.colors;
    return ExcludeSemantics(
      child: Wrap(
        spacing: Space.l,
        runSpacing: Space.s,
        children: [
          for (final st in const [
            DayStatus.taken,
            DayStatus.partial,
            DayStatus.missed,
            DayStatus.none,
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DayCell(status: st, size: 14),
                const SizedBox(width: Space.xs),
                Text(
                  s.historyLegend(st),
                  style: MuiedType.caption.copyWith(color: c.inkMuted),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

extension on AppLocalizations {
  String historyStatus(DayStatus s, int taken, int due) => switch (s) {
    DayStatus.taken => historyStatusTaken,
    DayStatus.partial => historyStatusPartial(taken, due),
    DayStatus.missed => historyStatusMissed,
    DayStatus.upcoming => historyStatusUpcoming,
    DayStatus.none => historyStatusNone,
  };

  String historyLegend(DayStatus s) => switch (s) {
    DayStatus.taken => historyLegendTaken,
    DayStatus.partial => historyLegendPartial,
    DayStatus.missed => historyLegendMissed,
    DayStatus.upcoming => historyLegendUpcoming,
    DayStatus.none => historyLegendNone,
  };
}
