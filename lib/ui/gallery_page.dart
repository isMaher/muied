import 'package:flutter/material.dart';

import 'ui.dart';

/// Debug-only page at /dev/gallery that shows every component in one
/// scroll. Copy is sample data in English on purpose.
class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  String _period = 'all';
  String _type = 'visit';
  DateTime? _date = DateTime(2026, 12, 20);
  TimeOfDay? _time = const TimeOfDay(hour: 8, minute: 30);
  String? _blood = 'O+';
  bool _lock = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget pad(Widget child) => Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.screen),
      child: child,
    );
    Widget gap([double h = Space.l]) => SizedBox(height: h);

    return MuiedScaffold(
      title: 'Design gallery',
      actions: [
        TextAction(label: 'Add', onPressed: () => showAddSheet(context)),
      ],
      bottomBar: BottomActionBar(
        primaryLabel: 'Save',
        onPrimary: () {},
        secondaryLabel: 'Cancel',
        onSecondary: () => Navigator.maybePop(context),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.only(bottom: Space.x4),
        children: [
          const SectionHeader(title: 'Mark and type'),
          pad(
            Row(
              children: [
                const MuiedMark(size: 64),
                const SizedBox(width: Space.l),
                const MuiedMark(size: 40, badge: false),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Muied مُعِدّ',
                        style: MuiedType.title.copyWith(color: c.ink),
                      ),
                      Text(
                        'Body 16/24 regular',
                        style: MuiedType.body.copyWith(color: c.ink),
                      ),
                      Text(
                        'Caption 12/16 · 08:30',
                        style: MuiedType.caption.tabular.copyWith(
                          color: c.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          gap(),
          pad(
            Text('Display 32', style: MuiedType.display.copyWith(color: c.ink)),
          ),

          const SectionHeader(title: 'Buttons'),
          pad(
            Wrap(
              spacing: Space.m,
              runSpacing: Space.m,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PrimaryButton(label: 'Add record', onPressed: () {}),
                SecondaryButton(label: 'Edit', onPressed: () {}),
                TextAction(label: 'Show all', onPressed: () {}),
                PrimaryButton(
                  label: 'Call 997',
                  danger: true,
                  onPressed: () {},
                ),
                const PrimaryButton(label: 'Disabled', onPressed: null),
                PrimaryButton(label: 'Saving', loading: true, onPressed: () {}),
              ],
            ),
          ),
          gap(),
          pad(
            PrimaryButton(label: 'Create PDF', expand: true, onPressed: () {}),
          ),

          const SectionHeader(title: 'Countdown pills'),
          pad(
            const Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                CountdownPill(label: '2h 13m'),
                CountdownPill(label: 'in 2 days', tone: CountdownTone.accent),
                CountdownPill(label: 'Missed', tone: CountdownTone.urgent),
                CountdownPill(
                  label: 'Taken',
                  tone: CountdownTone.success,
                  icon: Icons.check,
                ),
              ],
            ),
          ),

          SectionHeader(
            title: 'My records',
            actionLabel: 'Show all',
            onAction: () {},
          ),
          MuiedTile(
            icon: Icons.description_outlined,
            title: 'Cardiology follow-up',
            subtitle: 'Dr. Sara Al-Harbi · King Khalid Hospital',
            meta: '12 Dec',
            onTap: () {},
          ),
          const Divider(indent: 72),
          MuiedTile(
            icon: Icons.science_outlined,
            tone: c.warning,
            title: 'Blood test',
            subtitle: 'HbA1c 5.9%',
            meta: '3 Dec',
            onTap: () {},
          ),
          const Divider(indent: 72),
          MuiedTile(
            icon: Icons.medication_outlined,
            tone: c.success,
            title: 'Metformin 500 mg',
            subtitle: 'After breakfast',
            trailing: const CountdownPill(
              label: '2h 13m',
              tone: CountdownTone.accent,
            ),
            onTap: () {},
          ),

          const SectionHeader(title: 'Grouped list'),
          MuiedGroup(
            dividerIndent: 72,
            children: [
              MuiedTile(
                icon: Icons.person_outline,
                title: 'Profile',
                showChevron: true,
                onTap: () {},
              ),
              MuiedTile(
                icon: Icons.lock_outline,
                title: 'App lock',
                subtitle: 'Fingerprint or device PIN',
                trailing: Switch(
                  value: _lock,
                  onChanged: (v) => setState(() => _lock = v),
                ),
              ),
              MuiedTile(
                icon: Icons.sos_outlined,
                tone: c.danger,
                title: 'SOS and emergency card',
                showChevron: true,
                onTap: () {},
              ),
            ],
          ),
          gap(),
          const MuiedGroup(
            children: [
              InfoRow(label: 'Blood type', value: 'O+'),
              InfoRow(label: 'Allergies', value: 'Penicillin, peanuts'),
            ],
          ),

          const SectionHeader(title: 'Filters'),
          pad(
            SegmentedFilter<String>(
              selected: _period,
              onChanged: (v) => setState(() => _period = v),
              segments: const [
                FilterSegment(value: 'all', label: 'All'),
                FilterSegment(value: 'med', label: 'Medicines'),
                FilterSegment(value: 'appt', label: 'Appointments'),
              ],
            ),
          ),
          gap(Space.m),
          SegmentedFilter<String>(
            scrollable: true,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: Space.screen,
            ),
            selected: _type,
            onChanged: (v) => setState(() => _type = v),
            segments: const [
              FilterSegment(value: 'visit', label: 'Visits'),
              FilterSegment(value: 'lab', label: 'Lab results'),
              FilterSegment(value: 'scan', label: 'Scans'),
              FilterSegment(value: 'rx', label: 'Prescriptions'),
              FilterSegment(value: 'other', label: 'Other'),
            ],
          ),

          const SectionHeader(title: 'Fields'),
          pad(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const LabeledField(
                  label: 'Title',
                  hint: 'For example: eye check-up',
                ),
                gap(),
                const LabeledField(
                  label: 'Phone',
                  initialValue: '05',
                  errorText: 'Enter a 10-digit phone number',
                  keyboardType: TextInputType.phone,
                ),
                gap(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LabeledDateField(
                        label: 'Date',
                        value: _date,
                        onChanged: (v) => setState(() => _date = v),
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: LabeledTimeField(
                        label: 'Time',
                        value: _time,
                        onChanged: (v) => setState(() => _time = v),
                      ),
                    ),
                  ],
                ),
                gap(),
                LabeledDropdownField<String>(
                  label: 'Blood type',
                  value: _blood,
                  onChanged: (v) => setState(() => _blood = v),
                  items: [
                    for (final b in const ['A+', 'A-', 'B+', 'O+', 'O-', 'AB+'])
                      DropdownMenuItem(value: b, child: Text(b)),
                  ],
                ),
                gap(Space.s),
                const MoreDetails(
                  children: [
                    LabeledField(label: 'Diagnosis'),
                    LabeledField(label: 'Notes', maxLines: 3),
                  ],
                ),
              ],
            ),
          ),

          const SectionHeader(title: 'Empty states'),
          EmptyState(
            message:
                'Your visits, lab results and prescriptions will be kept here.',
            actionLabel: 'Add record',
            onAction: () => showAddSheet(context),
          ),
          const Divider(indent: Space.screen, endIndent: Space.screen),
          EmptyState(
            compact: true,
            art: EmptyArt.reminders,
            message: 'No reminders for today.',
            actionLabel: 'Medicine reminder',
            onAction: () {},
          ),
          const EmptyState(
            compact: true,
            art: EmptyArt.chat,
            message: 'Ask about a symptom or a medicine.',
          ),

          const SectionHeader(title: 'Bottom navigation'),
          MuiedBottomNav(
            currentIndex: 1,
            onSelected: (_) {},
            destinations: const [
              MuiedNavDestination(icon: Icons.home_outlined, label: 'Home'),
              MuiedNavDestination(
                icon: Icons.folder_outlined,
                selectedIcon: Icons.folder_rounded,
                label: 'Records',
              ),
              MuiedNavDestination(
                icon: Icons.alarm_outlined,
                label: 'Reminders',
              ),
              MuiedNavDestination(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Doctor.AI',
              ),
              MuiedNavDestination(
                icon: Icons.more_horiz_rounded,
                label: 'More',
              ),
            ],
          ),

          const SectionHeader(title: 'Hero band'),
          pad(
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.section),
              child: SizedBox(
                height: 220,
                child: MuiedScaffold.hero(
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good evening, Issam',
                        style: MuiedType.title.copyWith(color: c.onBand),
                      ),
                      Text(
                        'Sunday, 20 December',
                        style: MuiedType.label.copyWith(
                          color: c.onBand.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                  body: const Center(child: Text('Sheet')),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
