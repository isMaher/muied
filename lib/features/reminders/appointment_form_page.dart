import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';
import '../../core/time/time_format.dart';
import '../../l10n/l10n.dart';
import '../../ui/discard_changes_guard.dart';
import '../../ui/tokens.dart';
import '../records/data/records_repository.dart';
import 'data/appointments_repository.dart';
import 'reminders_sync.dart';
import 'reminders_text.dart';
import 'reminders_widgets.dart';

const _remindOptions = [15, 30, 60, 120, 1440];

class AppointmentFormPage extends ConsumerStatefulWidget {
  const AppointmentFormPage({super.key, this.appointmentId, this.recordId});
  final int? appointmentId;
  final int? recordId;

  @override
  ConsumerState<AppointmentFormPage> createState() =>
      _AppointmentFormPageState();
}

class _AppointmentFormPageState extends ConsumerState<AppointmentFormPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _hospital = TextEditingController();
  final _doctor = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _at;
  DateTime? _originalAt;
  int _remind = 60;
  bool _dateError = false;
  String? _dateMessage;
  bool _loaded = false;
  Appointment? _existing;
  int? _recordId;
  String? _recordTitle;

  /// Form values when opened, to tell whether Back would drop changes.
  String? _initial;

  List<TextEditingController> get _texts => [
    _title,
    _hospital,
    _doctor,
    _notes,
  ];

  String _snapshot() => [
    for (final c in _texts) c.text,
    _at?.millisecondsSinceEpoch,
    _remind,
    _recordId,
  ].join('\u0000');

  bool _isDirty() => _initial != null && _snapshot() != _initial;

  @override
  void initState() {
    super.initState();
    _recordId = widget.recordId;
    _loadRecordTitle();
    if (widget.appointmentId == null) {
      _loaded = true;
      _initial = _snapshot();
    } else {
      _load();
    }
  }

  Future<void> _loadRecordTitle() async {
    final id = _recordId;
    if (id == null) return;
    final r = await ref.read(recordsRepositoryProvider).get(id);
    if (mounted && r != null) setState(() => _recordTitle = r.title);
  }

  Future<void> _load() async {
    final a = await ref
        .read(appointmentsRepositoryProvider)
        .get(widget.appointmentId!);
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _existing = a;
      if (a != null) {
        _title.text = a.title;
        _hospital.text = a.hospital;
        _doctor.text = a.doctor;
        _notes.text = a.notes;
        _at = a.scheduledAt;
        _originalAt = a.scheduledAt;
        _remind = a.remindBeforeMinutes;
        _recordId = a.recordId;
        _loadRecordTitle();
      }
      _initial = _snapshot();
    });
  }

  @override
  void dispose() {
    for (final c in [_title, _hospital, _doctor, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = ref.read(reminderClockProvider)();
    final base = _at ?? now;
    final d = await showDatePicker(
      context: context,
      initialDate: base.isBefore(now) ? now : base,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
    );
    if (t == null) return;
    setState(() {
      _at = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      _dateError = false;
    });
  }

  Future<void> _save() async {
    final s = context.l10n;
    final now = ref.read(reminderClockProvider)();
    final ok = _form.currentState!.validate();
    final unchanged = _existing != null && _at == _originalAt;
    final dateOk = unchanged || isFutureAppointment(_at, now);
    setState(() {
      _dateError = !dateOk;
      _dateMessage = _at == null
          ? s.remindersRequired
          : s.remindersMustBeFuture;
    });
    if (!ok || !dateOk) return;
    final repo = ref.read(appointmentsRepositoryProvider);
    final existing = _existing;
    if (existing == null) {
      await repo.add(
        AppointmentsCompanion.insert(
          title: _title.text.trim(),
          scheduledAt: _at!,
          hospital: Value(_hospital.text.trim()),
          doctor: Value(_doctor.text.trim()),
          notes: Value(_notes.text.trim()),
          remindBeforeMinutes: Value(_remind),
          recordId: Value(_recordId),
        ),
      );
    } else {
      await repo.update(
        existing.copyWith(
          title: _title.text.trim(),
          scheduledAt: _at!,
          hospital: _hospital.text.trim(),
          doctor: _doctor.text.trim(),
          notes: _notes.text.trim(),
          remindBeforeMinutes: _remind,
        ),
      );
    }
    await ref.read(remindersSyncProvider).afterReminderSaved(now);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final s = context.l10n;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(s.remindersDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => c.pop(false),
            child: Text(s.remindersCancel),
          ),
          TextButton(
            onPressed: () => c.pop(true),
            child: Text(s.remindersDelete),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await ref
        .read(appointmentsRepositoryProvider)
        .delete(widget.appointmentId!);
    await ref
        .read(remindersSyncProvider)
        .resyncAll(ref.read(reminderClockProvider)());
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => DiscardChangesGuard(
    isDirty: _isDirty,
    listenable: Listenable.merge(_texts),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final dateFmt = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RemFormHeader(
              widget.appointmentId == null
                  ? s.remindersNewAppointment
                  : s.remindersEditAppointment,
              // maybePop so the unsaved-changes guard runs.
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: !_loaded
                  ? const Center(child: CircularProgressIndicator())
                  : Form(
                      key: _form,
                      child: ListView(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          Space.screen,
                          Space.l,
                          Space.screen,
                          Space.xl,
                        ),
                        children: [
                          if (_recordTitle != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                bottom: Space.l,
                              ),
                              child: Text(
                                s.remindersFromRecord(_recordTitle!),
                                style: MuiedType.label.copyWith(
                                  color: c.inkMuted,
                                ),
                              ),
                            ),
                          RemLabeledField(
                            label: s.remindersAppointmentTitle,
                            controller: _title,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? s.remindersRequired
                                : null,
                          ),
                          RemPickerField(
                            key: const Key('appointment-date'),
                            label: s.remindersDateTime,
                            value: _at == null
                                ? null
                                : '${dateFmt.format(_at!)} ${formatTime(context, _at!)}',
                            placeholder: s.remindersChooseDateTime,
                            error: _dateError
                                ? (_dateMessage ?? s.remindersRequired)
                                : null,
                            icon: Icons.event_outlined,
                            onTap: _pickDateTime,
                          ),
                          RemLabeledField(
                            label: s.remindersHospital,
                            controller: _hospital,
                          ),
                          RemLabeledField(
                            label: s.remindersDoctor,
                            controller: _doctor,
                          ),
                          RemDropdownField<int>(
                            label: s.remindersRemindBefore,
                            value: _remindOptions.contains(_remind)
                                ? _remind
                                : _remindOptions[2],
                            items: [
                              for (final m in _remindOptions)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(s.remindersRemindOption(m)),
                                ),
                            ],
                            onChanged: (v) => setState(() => _remind = v ?? 60),
                          ),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              bottom: Space.l,
                              top: Space.xs,
                            ),
                            child: Text(
                              s.remindersDayBeforeNote,
                              style: MuiedType.caption.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          ),
                          RemLabeledField(
                            label: s.remindersNotes,
                            controller: _notes,
                            maxLines: 3,
                          ),
                          if (widget.appointmentId != null)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: RemTextAction(
                                label: s.remindersDelete,
                                danger: true,
                                onPressed: _delete,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            RemBottomActionBar(
              children: [
                RemButton(
                  label: s.remindersCancel,
                  onPressed: () => Navigator.maybePop(context),
                ),
                RemButton(
                  label: s.remindersSave,
                  primary: true,
                  onPressed: _save,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
