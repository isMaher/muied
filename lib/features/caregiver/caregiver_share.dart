import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/db/database.dart';
import '../../core/time/time_format.dart';
import '../../l10n/l10n.dart';
import '../../ui/ui.dart';
import '../history/history_providers.dart' show historyRepositoryProvider;
import '../reminders/reminders_sync.dart' show reminderClockProvider;
import 'caregiver_message.dart';

/// Opens the system share sheet with plain text; overridable in tests.
final textSharerProvider = Provider<Future<void> Function(String text)>(
  (ref) =>
      (text) => SharePlus.instance.share(ShareParams(text: text)),
);

enum CaregiverReport { today, week }

/// Icon button for a page header: picks a report, then shares it.
class CaregiverShareButton extends ConsumerWidget {
  const CaregiverShareButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    return IconButton(
      key: const ValueKey('caregiver-share'),
      tooltip: s.caregiverShareAction,
      icon: const Icon(Icons.ios_share),
      onPressed: () => shareCaregiverStatus(context, ref),
    );
  }
}

/// Asks which report to send, builds it from the database and opens the
/// share sheet. Nothing leaves the device unless the user picks a target.
Future<void> shareCaregiverStatus(BuildContext context, WidgetRef ref) async {
  final lang = Localizations.localeOf(context).languageCode;
  final s = context.l10n;
  final c = MuiedColors.of(context);
  final choice = await showModalBottomSheet<CaregiverReport>(
    context: context,
    useRootNavigator: true,
    backgroundColor: c.surface,
    elevation: 0,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.section)),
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                s.caregiverSheetTitle,
                style: MuiedType.headline.copyWith(color: c.ink),
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(
              s.caregiverPrivacy,
              style: MuiedType.label.copyWith(color: c.inkMuted),
            ),
            const SizedBox(height: Space.m),
            MuiedTile(
              key: const ValueKey('caregiver-today'),
              icon: Icons.today_outlined,
              title: s.caregiverToday,
              subtitle: s.caregiverTodayHint,
              subtitleMaxLines: 2,
              showChevron: true,
              onTap: () => Navigator.of(sheet).pop(CaregiverReport.today),
            ),
            const Divider(indent: 72),
            MuiedTile(
              key: const ValueKey('caregiver-week'),
              icon: Icons.date_range_outlined,
              title: s.caregiverWeek,
              subtitle: s.caregiverWeekHint,
              subtitleMaxLines: 2,
              showChevron: true,
              onTap: () => Navigator.of(sheet).pop(CaregiverReport.week),
            ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;

  final now = ref.read(reminderClockProvider)().toLocal();
  final repo = ref.read(historyRepositoryProvider);
  final from = DateTime(now.year, now.month, now.day - 6);
  final to = DateTime(now.year, now.month, now.day + 2);
  final List<Medicine> meds = await repo.watchMedicines().first;
  final List<DoseLog> logs = await repo.watchLogsBetween(from, to).first;
  if (!context.mounted) return;
  final builder = CaregiverMessage(
    lang: lang,
    time: (t) => formatTime(context, t),
  );
  final text = switch (choice) {
    CaregiverReport.today => builder.today(
      medicines: meds,
      logs: logs,
      now: now,
    ),
    CaregiverReport.week => builder.week(medicines: meds, logs: logs, now: now),
  };
  await ref.read(textSharerProvider)(text);
}
