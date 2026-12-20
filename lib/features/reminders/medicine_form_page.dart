import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../ui/tokens.dart';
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
  final _shape = TextEditingController();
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
        _shape.text = m.form;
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
    for (final c in [_name, _dose, _shape, _remarks]) {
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
          form: Value(_shape.text.trim()),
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
          form: _shape.text.trim(),
          remarks: Value(
            _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
          ),
          active: _active,
        ),
      );
    }
    await ref
        .read(remindersSyncProvider)
        .afterReminderSaved(ref.read(reminderClockProvider)());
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
    final c = MuiedColors.of(context);
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    String? req(String? v) =>
        (v == null || v.trim().isEmpty) ? s.required : null;
    final endBad = _end != null && _end!.isBefore(_start);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RemFormHeader(
              widget.medicineId == null ? s.newMedicine : s.editMedicine,
              onBack: () => context.pop(),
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
                                s.fromRecord(_recordTitle!),
                                style: MuiedType.label.copyWith(
                                  color: c.inkMuted,
                                ),
                              ),
                            ),
                          RemLabeledField(
                            label: s.name,
                            controller: _name,
                            validator: req,
                          ),
                          RemLabeledField(label: s.dose, controller: _dose),
                          RemLabeledField(
                            label: s.formLabel,
                            controller: _shape,
                            hint: s.formHint,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.times,
                                  style: MuiedType.label.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              RemTextAction(
                                label: s.addTime,
                                onPressed: _addTime,
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: Space.s,
                            runSpacing: Space.s,
                            children: [
                              for (final t in _times)
                                RemTimePill(
                                  time: t,
                                  onRemove: () =>
                                      setState(() => _times.remove(t)),
                                ),
                            ],
                          ),
                          if (_timesError)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: Space.xs,
                              ),
                              child: Text(
                                s.addOneTime,
                                style: MuiedType.caption.copyWith(
                                  color: c.danger,
                                ),
                              ),
                            ),
                          const SizedBox(height: Space.l),
                          RemPickerField(
                            label: s.startDate,
                            value: fmt.format(_start),
                            onTap: () async {
                              final d = await _pickDate(_start);
                              if (d != null) setState(() => _start = d);
                            },
                          ),
                          RemPickerField(
                            label: s.endDate,
                            value: _end == null ? null : fmt.format(_end!),
                            placeholder: '-',
                            error: endBad ? s.endBeforeStart : null,
                            trailing: _end == null
                                ? null
                                : RemTextAction(
                                    label: s.clear,
                                    onPressed: () =>
                                        setState(() => _end = null),
                                  ),
                            onTap: () async {
                              final d = await _pickDate(_end ?? _start);
                              if (d != null) setState(() => _end = d);
                            },
                          ),
                          RemSwitchRow(
                            label: s.active,
                            value: _active,
                            onChanged: (v) => setState(() => _active = v),
                          ),
                          RemLabeledField(
                            label: s.remarks,
                            controller: _remarks,
                            maxLines: 3,
                          ),
                          if (widget.medicineId != null)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: RemTextAction(
                                label: s.delete,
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
                RemButton(label: s.cancel, onPressed: () => context.pop()),
                RemButton(label: s.save, primary: true, onPressed: _save),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
