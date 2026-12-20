import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import 'reminders_strings.dart';
import 'reminders_sync.dart';
import 'reminders_widgets.dart';

class MedicineFormPage extends ConsumerStatefulWidget {
  const MedicineFormPage({super.key, this.medicineId, this.recordId});
  final int? medicineId;
  final int? recordId;

  @override
  ConsumerState<MedicineFormPage> createState() => _MedicineFormPageState();
}

class _MedicineFormPageState extends ConsumerState<MedicineFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _dose = TextEditingController();
  final _remarks = TextEditingController();
  final _times = <String>[];
  late DateTime _start;
  DateTime? _end;
  bool _active = true;
  bool _timesError = false;
  bool _loaded = false;
  Medicine? _existing;
  int? _recordId;
  String? _recordTitle;

  @override
  void initState() {
    super.initState();
    final now = ref.read(reminderClockProvider)();
    _start = DateTime(now.year, now.month, now.day);
    _recordId = widget.recordId;
    _loadRecordTitle();
    if (widget.medicineId == null) {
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
    final all = await ref.read(medicinesRepositoryProvider).watchAll().first;
    final m = all.where((m) => m.id == widget.medicineId).firstOrNull;
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _existing = m;
      if (m != null) {
        _name.text = m.name;
        _dose.text = m.dose;
        _remarks.text = m.remarks ?? '';
        _recordId = m.recordId;
        _loadRecordTitle();
        _times.addAll(m.timesOfDay);
        _start = m.startDate;
        _end = m.endDate;
        _active = m.active;
      }
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _dose, _remarks]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (t == null) return;
    final v = '${two(t.hour)}:${two(t.minute)}';
    setState(() {
      if (!_times.contains(v)) _times.add(v);
      _times.sort();
      _timesError = false;
    });
  }

  Future<DateTime?> _pickDate(DateTime initial) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  Future<void> _resync() => ref
      .read(remindersSyncProvider)
      .resyncAll(ref.read(reminderClockProvider)());

  Future<void> _save() async {
    final ok = _form.currentState!.validate();
    final endBad = _end != null && _end!.isBefore(_start);
    setState(() => _timesError = _times.isEmpty);
    if (!ok || _times.isEmpty || endBad) return;
    final repo = ref.read(medicinesRepositoryProvider);
    final existing = _existing;
    if (existing == null) {
      await repo.add(
        MedicinesCompanion.insert(
          name: _name.text.trim(),
          timesOfDay: List.of(_times),
          startDate: _start,
          endDate: Value(_end),
          dose: Value(_dose.text.trim()),
          remarks: Value(
            _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
          ),
          recordId: Value(_recordId),
          active: Value(_active),
        ),
      );
    } else {
      await repo.update(
        existing.copyWith(
          name: _name.text.trim(),
          timesOfDay: List.of(_times),
          startDate: _start,
          endDate: Value(_end),
          dose: _dose.text.trim(),
          remarks: Value(
            _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
          ),
          active: _active,
        ),
      );
    }
    await _resync();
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
    await ref.read(medicinesRepositoryProvider).delete(widget.medicineId!);
    await _resync();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = RemindersStrings.of(context);
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final err = Theme.of(context).colorScheme.error;
    String? req(String? v) =>
        (v == null || v.trim().isEmpty) ? s.required : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.medicineId == null ? s.newMedicine : s.editMedicine,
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
                    controller: _name,
                    decoration: InputDecoration(labelText: s.name),
                    validator: req,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _dose,
                    decoration: InputDecoration(labelText: s.dose),
                  ),
                  const SizedBox(height: 16),
                  Text(s.frequency, style: bold),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in _times)
                        InputChip(
                          label: Text(t),
                          onDeleted: () => setState(() => _times.remove(t)),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.access_time, size: 18),
                        label: Text(s.addTime),
                        onPressed: _addTime,
                      ),
                    ],
                  ),
                  if (_timesError)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 6),
                      child: Text(s.addOneTime, style: TextStyle(color: err)),
                    ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.startDate),
                    subtitle: Text(fmt.format(_start)),
                    trailing: const Icon(Icons.calendar_today, size: 20),
                    onTap: () async {
                      final d = await _pickDate(_start);
                      if (d != null) setState(() => _start = d);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.endDate),
                    subtitle: Text(_end == null ? '-' : fmt.format(_end!)),
                    trailing: _end == null
                        ? const Icon(Icons.calendar_today, size: 20)
                        : TextButton(
                            onPressed: () => setState(() => _end = null),
                            child: Text(s.clear),
                          ),
                    onTap: () async {
                      final d = await _pickDate(_end ?? _start);
                      if (d != null) setState(() => _end = d);
                    },
                  ),
                  if (_end != null && _end!.isBefore(_start))
                    Text(s.endBeforeStart, style: TextStyle(color: err)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.active),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                  TextFormField(
                    controller: _remarks,
                    decoration: InputDecoration(labelText: s.remarks),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: thinFilled(context),
                    onPressed: _save,
                    child: Text(s.save),
                  ),
                  if (widget.medicineId != null) ...[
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
