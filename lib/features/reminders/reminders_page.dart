import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import 'countdown.dart';
import 'reminders_providers.dart';
import 'reminders_strings.dart';
import 'reminders_sync.dart';
import 'reminders_widgets.dart';

class _Item {
  _Item.medicine(Medicine this.medicine, this.due) : appointment = null;
  _Item.appointment(Appointment this.appointment)
    : medicine = null,
      due = appointment.scheduledAt;

  final Medicine? medicine;
  final Appointment? appointment;
  final DateTime? due;
}

class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  Future<void> _add(BuildContext context) async {
    final s = RemindersStrings.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Text(s.chooseType, style: bold),
            ),
            ListTile(
              leading: const Icon(Icons.medication_outlined),
              title: Text(s.addMedicine),
              onTap: () => c.pop('medicine'),
            ),
            ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text(s.addAppointment),
              onTap: () => c.pop('appointment'),
            ),
          ],
        ),
      ),
    );
    if (choice != null && context.mounted) {
      context.push('/reminders/$choice/new');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = RemindersStrings.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final filter = ref.watch(reminderFilterProvider);
    final now = ref.watch(reminderClockProvider)();
    final meds = ref.watch(medicinesStreamProvider).value ?? const <Medicine>[];
    final appts =
        ref.watch(appointmentsStreamProvider).value ?? const <Appointment>[];
    final doses = ref.watch(todayDosesProvider).value ?? const <DoseSlot>[];
    final theme = Theme.of(context);
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm();

    final items =
        <_Item>[
          if (filter != ReminderFilter.appointments)
            for (final m in meds) _Item.medicine(m, nextDue(m, now)),
          if (filter != ReminderFilter.medicines)
            for (final a in appts) _Item.appointment(a),
        ]..sort((a, b) {
          // Upcoming first (soonest), then items with nothing upcoming.
          DateTime? key(_Item i) =>
              (i.due != null && i.due!.isAfter(now)) ? i.due : null;
          final ka = key(a), kb = key(b);
          if (ka == null && kb == null) return 0;
          if (ka == null) return 1;
          if (kb == null) return -1;
          return ka.compareTo(kb);
        });

    return Scaffold(
      appBar: AppBar(title: Text(s.title, style: bold)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              style: thinFilled(context),
              onPressed: () => _add(context),
              child: Text(s.newReminder),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final f in ReminderFilter.values)
                ChoiceChip(
                  label: Text(switch (f) {
                    ReminderFilter.all => s.all,
                    ReminderFilter.medicines => s.medicines,
                    ReminderFilter.appointments => s.appointments,
                  }),
                  selected: filter == f,
                  onSelected: (_) =>
                      ref.read(reminderFilterProvider.notifier).set(f),
                ),
            ],
          ),
          if (filter != ReminderFilter.appointments) ...[
            const SizedBox(height: 16),
            Text(s.todayDoses, style: theme.textTheme.titleMedium?.merge(bold)),
            const SizedBox(height: 8),
            if (doses.isEmpty)
              Text(s.noDosesToday)
            else
              for (final d in doses) _DoseTile(slot: d),
          ],
          const SizedBox(height: 16),
          if (items.isEmpty)
            Text(s.noReminders)
          else
            for (final i in items)
              if (i.medicine != null)
                _ReminderCard(
                  icon: Icons.medication_outlined,
                  title: i.medicine!.name,
                  subtitle: [
                    if (i.medicine!.dose.isNotEmpty) i.medicine!.dose,
                    i.medicine!.timesOfDay.join('  '),
                  ].join(' - '),
                  chips: medicineChips(i.medicine!, now, ar),
                  onTap: () =>
                      context.push('/reminders/medicine/${i.medicine!.id}'),
                )
              else
                _ReminderCard(
                  icon: Icons.event_outlined,
                  title: i.appointment!.title,
                  subtitle: [
                    fmt.format(i.appointment!.scheduledAt),
                    i.appointment!.hospital,
                  ].where((e) => e.isNotEmpty).join(' - '),
                  chips: [
                    appointmentChip(i.appointment!, now, ar) ??
                        s.pastAppointment,
                  ],
                  onTap: () => context.push(
                    '/reminders/appointment/${i.appointment!.id}',
                  ),
                ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.chips,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: bold),
                    if (subtitle.isNotEmpty) Text(subtitle),
                    if (chips.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final c in chips)
                            Chip(
                              label: Text(c),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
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

class _DoseTile extends ConsumerWidget {
  const _DoseTile({required this.slot});
  final DoseSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = RemindersStrings.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Text(hhmm(slot.scheduledAt), style: bold),
      title: Text(
        [
          slot.medicine.name,
          slot.medicine.dose,
        ].where((e) => e.isNotEmpty).join(' - '),
      ),
      trailing: slot.taken
          ? Chip(
              avatar: const Icon(Icons.check, size: 18),
              label: Text(s.takenDone),
              visualDensity: VisualDensity.compact,
            )
          : OutlinedButton(
              style: thinOutlined(context),
              onPressed: () => ref
                  .read(medicinesRepositoryProvider)
                  .markTaken(
                    slot.medicine.id,
                    slot.scheduledAt,
                    ref.read(reminderClockProvider)(),
                  ),
              child: Text(s.taken),
            ),
    );
  }
}
