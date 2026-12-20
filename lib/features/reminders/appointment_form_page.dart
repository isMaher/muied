import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/notifications/schedule.dart';
import 'reminders_strings.dart';
import 'reminders_sync.dart';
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

  @override
  void initState() {
    super.initState();
    _recordId = widget.recordId;
    _loadRecordTitle();
    if (widget.appointmentId == null) {
      _loaded = true;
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
    final s = RemindersStrings.of(context);
    final now = ref.read(reminderClockProvider)();
    final ok = _form.currentState!.validate();
    final unchanged = _existing != null && _at == _originalAt;
    final dateOk = unchanged || isFutureAppointment(_at, now);
    setState(() {
      _dateError = !dateOk;
      _dateMessage = _at == null ? s.required : s.mustBeFuture;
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
    await ref.read(remindersSyncProvider).resyncAll(now);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final s = RemindersStrings.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(s.deleteConfirm),
        actions: [
          TextButton(onPressed: () => c.pop(false), child: Text(s.cancel)),
          TextButton(onPressed: () => c.pop(true), child: Text(s.delete)),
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
  Widget build(BuildContext context) {
    final s = RemindersStrings.of(context);
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm();
    final err = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.appointmentId == null ? s.newAppointment : s.editAppointment,
          style: bold,
        ),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsetsDirectional.all(16),
                children: [
                  if (_recordTitle != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 12),
                      child: Text(
                        s.fromRecord(_recordTitle!),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  TextFormField(
                    controller: _title,
                    decoration: InputDecoration(labelText: s.name),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? s.required : null,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    key: const Key('appointment-date'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.dateTime),
                    subtitle: Text(
                      _at == null ? s.chooseDateTime : fmt.format(_at!),
                    ),
                    trailing: const Icon(Icons.event, size: 20),
                    onTap: _pickDateTime,
                  ),
                  if (_dateError)
                    Text(
                      _dateMessage ?? s.required,
                      style: TextStyle(color: err),
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _hospital,
                    decoration: InputDecoration(labelText: s.hospital),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _doctor,
                    decoration: InputDecoration(labelText: s.doctor),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _remindOptions.contains(_remind)
                        ? _remind
                        : _remindOptions[2],
                    decoration: InputDecoration(labelText: s.remindBefore),
                    items: [
                      for (final m in _remindOptions)
                        DropdownMenuItem(
                          value: m,
                          child: Text(s.remindOption(m)),
                        ),
                    ],
                    onChanged: (v) => setState(() => _remind = v ?? 60),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.dayBeforeNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    decoration: InputDecoration(labelText: s.notes),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: thinFilled(context),
                    onPressed: _save,
                    child: Text(s.save),
                  ),
                  if (widget.appointmentId != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _delete,
                      child: Text(s.delete, style: TextStyle(color: err)),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
