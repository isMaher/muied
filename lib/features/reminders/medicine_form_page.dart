import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/notifications/schedule.dart';
import '../../core/time/time_format.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../records/data/records_repository.dart';
import 'data/medicines_repository.dart';
import 'reminders_sync.dart';
import 'reminders_text.dart';
import 'reminders_widgets.dart';

/// Choices offered for "every N days" and "every N hours".
const _dayIntervals = [2, 3, 4, 5, 6, 7, 10, 14, 21, 28, 30];
const _hourIntervals = [1, 2, 3, 4, 6, 8, 12];

/// "HH:mm" of the next full hour after [now] (23:10 gives 00:00).
String nextFullHour(DateTime now) => '${two((now.hour + 1) % 24)}:00';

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
  final _pillsLeft = TextEditingController();
  final _perDose = TextEditingController(text: '1');
  final _refillAt = TextEditingController(text: '7');
  final _times = <String>[];
  late DateTime _start;
  DateTime? _end;
  bool _active = true;
  ScheduleType _type = ScheduleType.daily;
  int _intervalDays = 2;
  int _weekdays = 0;
  int _intervalHours = 8;
  String _hoursFrom = '08:00';
  String _hoursUntil = '22:00';
  bool _timesError = false;
  bool _daysError = false;
  bool _loaded = false;
  Medicine? _existing;
  int? _recordId;
  String? _recordTitle;

  /// Form contents when loaded; leaving with different contents asks first.
  String? _initial;

  /// Pills left when loaded or last refilled; "I refilled" saves at once.
  String _initialPills = '';
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(reminderClockProvider)();
    _start = DateTime(now.year, now.month, now.day);
    _weekdays = weekdayBit(now.weekday);
    _recordId = widget.recordId;
    _loadRecordTitle();
    if (widget.medicineId == null) {
      _times.add(nextFullHour(now));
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
        _pillsLeft.text = m.pillsLeft?.toString() ?? '';
        _perDose.text = '${m.pillsPerDose}';
        _refillAt.text = '${m.refillAt}';
        _initialPills = _pillsLeft.text;
        _recordId = m.recordId;
        _loadRecordTitle();
        _type = m.scheduleType;
        if (m.scheduleType != ScheduleType.everyNHours) {
          _times.addAll(m.timesOfDay);
        }
        _intervalDays = m.intervalDays ?? _intervalDays;
        _weekdays = m.weekdays ?? _weekdays;
        _intervalHours = m.intervalHours ?? _intervalHours;
        _hoursFrom = m.hoursFrom ?? _hoursFrom;
        _hoursUntil = m.hoursUntil ?? _hoursUntil;
        _start = m.startDate;
        _end = m.endDate;
        _active = m.active;
      }
      _initial = _snapshot();
    });
  }

  String _snapshot() => [
    _name.text,
    _dose.text,
    _shape.text,
    _remarks.text,
    _times.join(','),
    _start.toIso8601String(),
    _end?.toIso8601String(),
    _active,
    _type.name,
    _intervalDays,
    _weekdays,
    _intervalHours,
    _hoursFrom,
    _hoursUntil,
    _perDose.text,
    _refillAt.text,
  ].join('|');

  bool get _dirty =>
      _loaded &&
      _initial != null &&
      (_snapshot() != _initial || _pillsLeft.text != _initialPills);

  bool get _tracksPills => _pillsLeft.text.trim().isNotEmpty;

  int? get _pillsLeftValue => int.tryParse(_pillsLeft.text.trim());
  int get _perDoseValue => int.tryParse(_perDose.text.trim()) ?? 1;
  int get _refillAtValue => int.tryParse(_refillAt.text.trim()) ?? 7;

  /// "I refilled": asks for the new count and saves it right away.
  Future<void> _refilled() async {
    final count = await showDialog<int>(
      context: context,
      builder: (_) => const _RefillDialog(),
    );
    final id = _existing?.id;
    if (count == null || id == null || !mounted) return;
    await ref.read(medicinesRepositoryProvider).setPillsLeft(id, count);
    if (!mounted) return;
    setState(() {
      _pillsLeft.text = '$count';
      _initialPills = _pillsLeft.text;
    });
  }

  /// Back, Cancel and the system back gesture all come here.
  Future<void> _leave() async {
    if (_dirty) {
      final s = context.l10n;
      final discard = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(s.remindersDiscardTitle),
          content: Text(s.remindersDiscardBody),
          actions: [
            TextButton(
              onPressed: () => c.pop(false),
              child: Text(s.remindersKeepEditing),
            ),
            TextButton(
              onPressed: () => c.pop(true),
              child: Text(s.remindersDiscard),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    _popNow();
  }

  /// Pops once PopScope has rebuilt with canPop true, so the guard does not
  /// catch a pop it allowed.
  void _popNow() {
    if (!mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _dose,
      _shape,
      _remarks,
      _pillsLeft,
      _perDose,
      _refillAt,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  TimeOfDay _tod(String hhmm) {
    final t = parseTimeOfDay(hhmm) ?? (hour: 8, minute: 0);
    return TimeOfDay(hour: t.hour, minute: t.minute);
  }

  Future<String?> _pickTime(String initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: _tod(initial),
    );
    return t == null ? null : '${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _addTime() async {
    final v = await _pickTime(nextFullHour(ref.read(reminderClockProvider)()));
    if (v == null) return;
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

  bool get _usesTimes => switch (_type) {
    ScheduleType.daily ||
    ScheduleType.everyNDays ||
    ScheduleType.weekdays => true,
    ScheduleType.everyNHours || ScheduleType.asNeeded => false,
  };

  bool get _hoursBad =>
      _type == ScheduleType.everyNHours &&
      hourlyTimes(_hoursFrom, _hoursUntil, _intervalHours).isEmpty;

  /// Times saved in timesOfDay: what the list, PDF and notifications show.
  List<String> get _savedTimes => switch (_type) {
    ScheduleType.everyNHours => hourlyTimes(
      _hoursFrom,
      _hoursUntil,
      _intervalHours,
    ),
    ScheduleType.asNeeded => const [],
    _ => List.of(_times),
  };

  Future<void> _save() async {
    final ok = _form.currentState!.validate();
    final endBad = _end != null && _end!.isBefore(_start);
    final timesMissing = _usesTimes && _times.isEmpty;
    final daysMissing = _type == ScheduleType.weekdays && _weekdays == 0;
    setState(() {
      _timesError = timesMissing;
      _daysError = daysMissing;
    });
    if (!ok || timesMissing || daysMissing || _hoursBad || endBad) return;
    final repo = ref.read(medicinesRepositoryProvider);
    final existing = _existing;
    final remarks = _remarks.text.trim().isEmpty ? null : _remarks.text.trim();
    final intervalDays = Value(
      _type == ScheduleType.everyNDays ? _intervalDays : null,
    );
    final weekdays = Value(_type == ScheduleType.weekdays ? _weekdays : null);
    final hourly = _type == ScheduleType.everyNHours;
    final intervalHours = Value(hourly ? _intervalHours : null);
    final hoursFrom = Value(hourly ? _hoursFrom : null);
    final hoursUntil = Value(hourly ? _hoursUntil : null);
    if (existing == null) {
      await repo.add(
        MedicinesCompanion.insert(
          name: _name.text.trim(),
          timesOfDay: _savedTimes,
          startDate: _start,
          endDate: Value(_end),
          dose: Value(_dose.text.trim()),
          form: Value(_shape.text.trim()),
          remarks: Value(remarks),
          recordId: Value(_recordId),
          active: Value(_active),
          scheduleType: Value(_type),
          intervalDays: intervalDays,
          weekdays: weekdays,
          intervalHours: intervalHours,
          hoursFrom: hoursFrom,
          hoursUntil: hoursUntil,
          pillsLeft: Value(_pillsLeftValue),
          pillsPerDose: Value(_perDoseValue),
          refillAt: Value(_refillAtValue),
        ),
      );
    } else {
      await repo.update(
        existing.copyWith(
          name: _name.text.trim(),
          timesOfDay: _savedTimes,
          startDate: _start,
          endDate: Value(_end),
          dose: _dose.text.trim(),
          form: _shape.text.trim(),
          remarks: Value(remarks),
          active: _active,
          scheduleType: _type,
          intervalDays: intervalDays,
          weekdays: weekdays,
          intervalHours: intervalHours,
          hoursFrom: hoursFrom,
          hoursUntil: hoursUntil,
          pillsLeft: Value(_pillsLeftValue),
          pillsPerDose: _perDoseValue,
          refillAt: _refillAtValue,
        ),
      );
    }
    await ref
        .read(remindersSyncProvider)
        .afterReminderSaved(ref.read(reminderClockProvider)());
    _popNow();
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
    await ref.read(medicinesRepositoryProvider).delete(widget.medicineId!);
    await _resync();
    _popNow();
  }

  /// Pills left (optional); with a count, pills per dose, the threshold
  /// and, for a saved medicine, "I refilled".
  List<Widget> _refillFields() {
    final l = context.l10n;
    String? atLeastOne(String? v) =>
        (int.tryParse(v?.trim() ?? '') ?? 0) < 1 ? l.wholeNumber : null;
    String? whole(String? v) =>
        int.tryParse(v?.trim() ?? '') == null ? l.wholeNumber : null;
    return [
      RemLabeledField(
        key: const Key('pills-left'),
        label: l.pillsLeft,
        controller: _pillsLeft,
        hint: l.pillsLeftHint,
        digitsOnly: true,
      ),
      if (_existing != null && _tracksPills)
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: Space.l),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: RemTextAction(
              key: const Key('i-refilled'),
              label: l.iRefilled,
              onPressed: _refilled,
            ),
          ),
        ),
      if (_tracksPills) ...[
        RemLabeledField(
          key: const Key('pills-per-dose'),
          label: l.pillsPerDose,
          controller: _perDose,
          validator: atLeastOne,
          digitsOnly: true,
        ),
        RemLabeledField(
          key: const Key('refill-at'),
          label: l.refillAt,
          controller: _refillAt,
          validator: whole,
          digitsOnly: true,
        ),
      ],
    ];
  }

  Widget _scheduleFields(AppLocalizations s, MuiedColors c) {
    String timeLabel(String hhmm) => formatTimeOfDay(context, _tod(hhmm));
    final timesSection = [
      Row(
        children: [
          Expanded(
            child: Text(
              s.remindersTimes,
              style: MuiedType.label.copyWith(
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
          ),
          RemTextAction(label: s.remindersAddTime, onPressed: _addTime),
        ],
      ),
      Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final t in _times)
            RemTimePill(
              time: t,
              onRemove: () => setState(() => _times.remove(t)),
            ),
        ],
      ),
      if (_timesError)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: Space.xs),
          child: Text(
            s.remindersAddOneTime,
            style: MuiedType.caption.copyWith(color: c.danger),
          ),
        ),
      const SizedBox(height: Space.l),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RemDropdownField<ScheduleType>(
          key: const Key('schedule-type'),
          label: s.remindersRepeats,
          value: _type,
          items: [
            for (final t in ScheduleType.values)
              DropdownMenuItem(
                value: t,
                child: Text(s.remindersScheduleType(t)),
              ),
          ],
          onChanged: (v) => setState(() {
            _type = v ?? _type;
            _timesError = false;
            _daysError = false;
          }),
        ),
        if (_type == ScheduleType.everyNDays)
          RemDropdownField<int>(
            key: const Key('interval-days'),
            label: s.remindersScheduleType(ScheduleType.everyNDays),
            value: _intervalDays,
            items: [
              for (final n in {
                ..._dayIntervals,
                _intervalDays,
              }.toList()..sort())
                DropdownMenuItem(
                  value: n,
                  child: Text(s.remindersEveryNDays(n)),
                ),
            ],
            onChanged: (v) => setState(() => _intervalDays = v ?? 2),
          ),
        if (_type == ScheduleType.weekdays) ...[
          Text(
            s.remindersDays,
            style: MuiedType.label.copyWith(
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: Space.s),
          _WeekdayPicker(
            mask: _weekdays,
            onChanged: (m) => setState(() {
              _weekdays = m;
              _daysError = false;
            }),
          ),
          if (_daysError)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: Space.xs),
              child: Text(
                s.remindersPickOneDay,
                style: MuiedType.caption.copyWith(color: c.danger),
              ),
            ),
          const SizedBox(height: Space.l),
        ],
        if (_usesTimes) ...timesSection,
        if (_type == ScheduleType.everyNHours) ...[
          RemDropdownField<int>(
            key: const Key('interval-hours'),
            label: s.remindersScheduleType(ScheduleType.everyNHours),
            value: _intervalHours,
            items: [
              for (final n in {
                ..._hourIntervals,
                _intervalHours,
              }.toList()..sort())
                DropdownMenuItem(
                  value: n,
                  child: Text(s.remindersEveryNHours(n)),
                ),
            ],
            onChanged: (v) => setState(() => _intervalHours = v ?? 8),
          ),
          Row(
            children: [
              Expanded(
                child: RemPickerField(
                  key: const Key('hours-from'),
                  label: s.remindersFromTime,
                  value: timeLabel(_hoursFrom),
                  icon: Icons.schedule,
                  onTap: () async {
                    final v = await _pickTime(_hoursFrom);
                    if (v != null) setState(() => _hoursFrom = v);
                  },
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: RemPickerField(
                  key: const Key('hours-until'),
                  label: s.remindersUntilTime,
                  value: timeLabel(_hoursUntil),
                  icon: Icons.schedule,
                  error: _hoursBad ? s.remindersUntilBeforeFrom : null,
                  onTap: () async {
                    final v = await _pickTime(_hoursUntil);
                    if (v != null) setState(() => _hoursUntil = v);
                  },
                ),
              ),
            ],
          ),
          if (!_hoursBad)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: Space.l),
              child: Text(
                hourlyTimes(
                  _hoursFrom,
                  _hoursUntil,
                  _intervalHours,
                ).map(timeLabel).join(' · '),
                style: MuiedType.label.copyWith(color: c.inkMuted),
              ),
            ),
        ],
        if (_type == ScheduleType.asNeeded)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: Space.l),
            child: Text(
              s.remindersAsNeededHint,
              style: MuiedType.label.copyWith(color: c.inkMuted),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    String? req(String? v) =>
        (v == null || v.trim().isEmpty) ? s.remindersRequired : null;
    final endBad = _end != null && _end!.isBefore(_start);
    return PopScope(
      canPop: _leaving || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              RemFormHeader(
                widget.medicineId == null
                    ? s.remindersNewMedicine
                    : s.remindersEditMedicine,
                onBack: _leave,
              ),
              Expanded(
                child: !_loaded
                    ? const Center(child: CircularProgressIndicator())
                    : Form(
                        key: _form,
                        onChanged: () => setState(() {}),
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
                              label: s.remindersName,
                              controller: _name,
                              validator: req,
                            ),
                            RemLabeledField(
                              label: s.remindersDose,
                              controller: _dose,
                            ),
                            RemLabeledField(
                              label: s.remindersFormLabel,
                              controller: _shape,
                              hint: s.remindersFormHint,
                            ),
                            _scheduleFields(s, c),
                            RemPickerField(
                              label: s.remindersStartDate,
                              value: fmt.format(_start),
                              onTap: () async {
                                final d = await _pickDate(_start);
                                if (d != null) setState(() => _start = d);
                              },
                            ),
                            RemPickerField(
                              label: s.remindersEndDate,
                              value: _end == null ? null : fmt.format(_end!),
                              placeholder: '-',
                              error: endBad ? s.remindersEndBeforeStart : null,
                              trailing: _end == null
                                  ? null
                                  : RemTextAction(
                                      label: s.remindersClear,
                                      onPressed: () =>
                                          setState(() => _end = null),
                                    ),
                              onTap: () async {
                                final d = await _pickDate(_end ?? _start);
                                if (d != null) setState(() => _end = d);
                              },
                            ),
                            ..._refillFields(),
                            RemSwitchRow(
                              label: s.remindersActive,
                              value: _active,
                              onChanged: (v) => setState(() => _active = v),
                            ),
                            RemLabeledField(
                              label: s.remindersNotes,
                              controller: _remarks,
                              maxLines: 3,
                            ),
                            if (widget.medicineId != null)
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
                  RemButton(label: s.remindersCancel, onPressed: _leave),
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
      ),
    );
  }
}

/// Seven round toggles, one per weekday, starting on the locale's first day.
class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({required this.mask, required this.onChanged});
  final int mask;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final locale = Localizations.localeOf(context).toString();
    final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    // 2024-01-07 is a Sunday; index 0 = Sunday as in firstDayOfWeekIndex.
    final days = [
      for (var i = 0; i < 7; i++) DateTime(2024, 1, 7 + (first + i) % 7),
    ];
    // Arabic short names are whole words; the one-letter form fits a circle.
    final short = Localizations.localeOf(context).languageCode == 'ar'
        ? DateFormat('EEEEE', locale)
        : DateFormat.E(locale);
    final full = DateFormat.EEEE(locale);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final d in days)
          Builder(
            builder: (context) {
              final bit = weekdayBit(d.weekday);
              final on = mask & bit != 0;
              return Semantics(
                container: true,
                button: true,
                selected: on,
                label: full.format(d),
                excludeSemantics: true,
                onTap: () => onChanged(mask ^ bit),
                child: InkWell(
                  key: Key('weekday-${d.weekday}'),
                  customBorder: const CircleBorder(),
                  onTap: () => onChanged(mask ^ bit),
                  child: AnimatedContainer(
                    duration: Motion.fast,
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? c.primary : c.surfaceMuted,
                    ),
                    child: Text(
                      short.format(d),
                      maxLines: 1,
                      style: MuiedType.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: on ? c.onPrimary : c.inkMuted,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Asks for the pills on hand after a refill; pops the count or null.
class _RefillDialog extends StatefulWidget {
  const _RefillDialog();

  @override
  State<_RefillDialog> createState() => _RefillDialogState();
}

class _RefillDialogState extends State<_RefillDialog> {
  final _count = TextEditingController();

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return AlertDialog(
      title: Text(context.l10n.refillDialogTitle),
      content: TextField(
        key: const Key('refill-count'),
        controller: _count,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(s.remindersCancel),
        ),
        TextButton(
          onPressed: () => context.pop(int.tryParse(_count.text.trim())),
          child: Text(s.remindersSave),
        ),
      ],
    );
  }
}
