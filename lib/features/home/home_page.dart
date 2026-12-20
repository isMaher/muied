import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'home_data.dart';
import 'home_strings.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  void _addSheet(BuildContext context, HomeStrings s) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(s.newRecord,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.of(sheet).pop();
                context.go('/records/new');
              },
            ),
            ListTile(
              leading: const Icon(Icons.alarm_add_outlined),
              title: Text(s.newReminder,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.of(sheet).pop();
                context.go('/reminders');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = HomeStrings.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final profile = ref.watch(homeProfileProvider).value;
    final dose = ref.watch(nextDoseProvider).value;
    final appts = ref.watch(upcomingAppointmentsProvider).value ?? const [];
    final records = ref.watch(recentRecordsProvider).value ?? const [];
    final now = ref.watch(homeClockProvider)();
    final timeFmt = DateFormat.jm(lang);
    final dayTime = DateFormat.MMMd(lang).add_jm();
    final dateFmt = DateFormat.yMMMd(lang);
    final name = (profile?.name ?? '').trim();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: scheme.primaryContainer,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 16),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    child: const Icon(Icons.person_outline),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(name.isEmpty ? s.fallbackName : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer)),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    onPressed: () => context.go('/more/sos'),
                    icon: const Icon(Icons.emergency_outlined, size: 20),
                    label: Text(s.sos,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              children: [
                _SectionCard(
                  title: s.myRecords,
                  showAll: s.showAll,
                  onShowAll: () => context.go('/records'),
                  children: records.isEmpty
                      ? [
                          _EmptyTile(
                              text: s.addFirstRecord,
                              onTap: () => context.go('/records/new'))
                        ]
                      : [
                          for (final r in records)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(r.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                  r.notes.trim().isEmpty ? r.hospital : r.notes,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              trailing: Text(dateFmt.format(r.date),
                                  style: Theme.of(context).textTheme.labelSmall),
                              onTap: () => context.push('/records/${r.id}'),
                            ),
                        ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: s.myReminders,
                  showAll: s.showAll,
                  onShowAll: () => context.go('/reminders'),
                  children: dose == null && appts.isEmpty
                      ? [
                          _EmptyTile(
                              text: s.addFirstReminder,
                              onTap: () => context.go('/reminders'))
                        ]
                      : [
                          if (dose != null)
                            _ReminderTile(
                              icon: Icons.medication_outlined,
                              title:
                                  '${dose.medicine.name}${dose.medicine.dose.isEmpty ? '' : ' · ${dose.medicine.dose}'}',
                              subtitle:
                                  '${s.nextDose} · ${timeFmt.format(dose.time)}',
                              chip: s.countdown(dose.time.difference(now)),
                            ),
                          for (final a in appts)
                            _ReminderTile(
                              icon: Icons.event_outlined,
                              title: a.title,
                              subtitle:
                                  '${s.appointment} · ${dayTime.format(a.scheduledAt)}',
                              chip: s.countdown(a.scheduledAt.difference(now)),
                            ),
                        ],
                ),
                const SizedBox(height: 72),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        onPressed: () => _addSheet(context, s),
        icon: const Icon(Icons.add),
        label: Text(s.add, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard(
      {required this.title,
      required this.showAll,
      required this.onShowAll,
      required this.children});
  final String title;
  final String showAll;
  final VoidCallback onShowAll;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
                TextButton(onPressed: onShowAll, child: Text(showAll)),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _EmptyTile extends StatelessWidget {
  const _EmptyTile({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.add_circle_outline,
            color: Theme.of(context).colorScheme.primary),
        title: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        onTap: onTap,
      );
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.chip});
  final IconData icon;
  final String title;
  final String subtitle;
  final String chip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(chip,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSecondaryContainer)),
          ),
        ],
      ),
    );
  }
}
