import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../l10n/l10n.dart';
import '../../ui/discard_changes_guard.dart';
import '../../ui/tokens.dart';
import 'data/attachment_picker.dart';
import 'data/records_repository.dart';
import 'record_dates.dart';
import 'record_type_label.dart';
import 'records_controller.dart';
import 'widgets/records_ui.dart';

/// Create ([recordId] null) or edit a record.
class RecordFormPage extends ConsumerStatefulWidget {
  const RecordFormPage({super.key, this.recordId});

  final int? recordId;

  @override
  ConsumerState<RecordFormPage> createState() => _RecordFormPageState();
}

class _RecordFormPageState extends ConsumerState<RecordFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _hospital = TextEditingController();
  final _doctor = TextEditingController();
  final _notes = TextEditingController();
  final _specialty = TextEditingController();
  final _complaint = TextEditingController();
  final _investigations = TextEditingController();
  final _diagnosis = TextEditingController();
  final _medication = TextEditingController();
  bool _moreOpen = false;
  RecordType _type = RecordType.visit;
  DateTime? _date;
  final List<PickedAttachment> _newFiles = [];
  List<Attachment> _existing = [];
  final List<Attachment> _removed = [];
  bool _loading = false;
  bool _saving = false;
  bool _dateError = false;

  /// Form values when opened, to tell whether Back would drop changes.
  String? _initial;

  List<TextEditingController> get _texts => [
    _title,
    _hospital,
    _doctor,
    _notes,
    _specialty,
    _complaint,
    _investigations,
    _diagnosis,
    _medication,
  ];

  String _snapshot() => [
    for (final c in _texts) c.text,
    _type.name,
    '${_date?.year}-${_date?.month}-${_date?.day}',
    _newFiles.length,
    _removed.length,
  ].join('\u0000');

  bool _isDirty() =>
      !_loading && !_saving && _initial != null && _snapshot() != _initial;

  @override
  void initState() {
    super.initState();
    final id = widget.recordId;
    if (id != null) {
      _loading = true;
      _load(id);
    } else {
      _date = DateTime.now();
      _initial = _snapshot();
    }
  }

  Future<void> _load(int id) async {
    final repo = ref.read(recordsRepositoryProvider);
    final r = await repo.get(id);
    final atts = await repo.watchAttachments(id).first;
    if (!mounted) return;
    setState(() {
      if (r != null) {
        _title.text = r.title;
        _hospital.text = r.hospital;
        _doctor.text = r.doctor;
        _notes.text = r.notes;
        _specialty.text = r.specialty ?? '';
        _complaint.text = r.complaint ?? '';
        _investigations.text = r.investigations ?? '';
        _diagnosis.text = r.diagnosis ?? '';
        _medication.text = r.medication ?? '';
        _moreOpen = [
          r.complaint,
          r.investigations,
          r.diagnosis,
          r.medication,
        ].any((v) => v != null && v.isNotEmpty);
        _type = r.type;
        _date = r.date;
      }
      _existing = atts;
      _loading = false;
      _initial = _snapshot();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _hospital.dispose();
    _doctor.dispose();
    _notes.dispose();
    _specialty.dispose();
    _complaint.dispose();
    _investigations.dispose();
    _diagnosis.dispose();
    _medication.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateError = false;
      });
    }
  }

  Future<void> _addFiles() async {
    final files = await ref.read(attachmentPickerProvider).pickFiles();
    if (files.isNotEmpty && mounted) setState(() => _newFiles.addAll(files));
  }

  Future<void> _takePhoto() async {
    final f = await ref.read(attachmentPickerProvider).takePhoto();
    if (f != null && mounted) setState(() => _newFiles.add(f));
  }

  /// Validates and saves. Returns the record id, or null when invalid.
  Future<int?> _persist() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _dateError = _date == null);
    if (!valid || _date == null) return null;
    setState(() => _saving = true);
    final int id;
    try {
      id = await ref
          .read(recordsControllerProvider.notifier)
          .save(
            id: widget.recordId,
            type: _type,
            title: _title.text.trim(),
            date: _date!,
            hospital: _hospital.text.trim(),
            doctor: _doctor.text.trim(),
            notes: _notes.text.trim(),
            specialty: _specialty.text,
            complaint: _complaint.text,
            investigations: _investigations.text,
            diagnosis: _diagnosis.text,
            medication: _medication.text,
            newFiles: _newFiles,
            removed: _removed,
          );
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.recordsSaveError)));
      }
      return null;
    }
    if (mounted) ref.invalidate(recordProvider(id));
    return id;
  }

  Future<void> _save() async {
    final id = await _persist();
    if (id != null && mounted) context.pop();
  }

  Future<void> _saveAndRemind() async {
    final id = await _persist();
    if (id == null || !mounted) return;
    await context.push('/reminders/medicine/new?recordId=$id');
    if (mounted) context.pop();
  }

  Widget _field(
    String key,
    TextEditingController c,
    String label, {
    int minLines = 1,
    int maxLines = 1,
  }) => RecordsLabeledField(
    fieldKey: ValueKey(key),
    controller: c,
    label: label,
    minLines: minLines,
    maxLines: maxLines,
  );

  @override
  Widget build(BuildContext context) => DiscardChangesGuard(
    isDirty: _isDirty,
    listenable: Listenable.merge(_texts),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final editing = widget.recordId != null;
    return RecordsCompactHeader(
      title: editing ? s.recordsEditRecord : s.recordsNewRecord,
      showBack: true,
      bottom: _loading
          ? null
          : RecordsBottomActionBar(
              children: [
                ThinButton(
                  key: const ValueKey('cancel-record'),
                  label: s.recordsCancel,
                  onPressed: _saving ? null : () => Navigator.maybePop(context),
                ),
                ThinButton(
                  key: const ValueKey('remind-record'),
                  label: s.recordsRemind,
                  kind: ThinButtonKind.tonal,
                  onPressed: _saving ? null : _saveAndRemind,
                ),
                ThinButton(
                  key: const ValueKey('save-record'),
                  label: s.recordsSave,
                  kind: ThinButtonKind.primary,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
      body: _loading
          ? const SizedBox.shrink()
          : Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.screen,
                  Space.xxl,
                  Space.screen,
                  Space.x3,
                ),
                children: [
                  RecordsLabeledField(
                    fieldKey: const ValueKey('field-title'),
                    controller: _title,
                    label: '${s.recordsRecordTitle} *',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? s.recordsRequiredField
                        : null,
                  ),
                  RecordsFieldShell(
                    label: s.recordsType,
                    child: RecordsSegmentedRow<RecordType>(
                      key: const ValueKey('field-type'),
                      segments: [
                        for (final t in RecordType.values)
                          (t, s.recordType(t), ValueKey('type-${t.name}')),
                      ],
                      isSelected: (t) => t == _type,
                      onTap: (t) => setState(() => _type = t),
                    ),
                  ),
                  RecordsFieldShell(
                    label: s.recordsDate,
                    child: InkWell(
                      key: const ValueKey('field-date'),
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(Radii.control),
                      child: InputDecorator(
                        decoration: recordsFieldDecoration(c).copyWith(
                          errorText: _dateError ? s.recordsRequiredField : null,
                          suffixIcon: Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: c.inkMuted,
                          ),
                        ),
                        child: Text(
                          _date == null ? '' : s.formatDate(_date!),
                          style: MuiedType.body.copyWith(color: c.ink),
                        ),
                      ),
                    ),
                  ),
                  _field('field-specialty', _specialty, s.recordsSpecialty),
                  _field('field-doctor', _doctor, s.recordsDoctor),
                  _field('field-hospital', _hospital, s.recordsHospital),
                  _MoreDetailsExpander(
                    key: const ValueKey('more-details'),
                    label: s.recordsMoreDetails,
                    open: _moreOpen,
                    onToggle: () => setState(() => _moreOpen = !_moreOpen),
                    children: [
                      _field(
                        'field-complaint',
                        _complaint,
                        s.recordsComplaint,
                        minLines: 2,
                        maxLines: 4,
                      ),
                      _field(
                        'field-investigations',
                        _investigations,
                        s.recordsInvestigations,
                        minLines: 2,
                        maxLines: 4,
                      ),
                      _field(
                        'field-diagnosis',
                        _diagnosis,
                        s.recordsDiagnosis,
                        minLines: 2,
                        maxLines: 4,
                      ),
                      _field(
                        'field-medication',
                        _medication,
                        s.recordsMedication,
                        minLines: 2,
                        maxLines: 4,
                      ),
                    ],
                  ),
                  _field(
                    'field-notes',
                    _notes,
                    s.recordsNotes,
                    minLines: 3,
                    maxLines: 6,
                  ),
                  const SizedBox(height: Space.s),
                  _AttachmentsArea(
                    title: s.recordsAttachments,
                    rows: [
                      for (final a in _existing)
                        if (!_removed.contains(a))
                          _AttachmentRow(
                            name: a.originalName,
                            mime: a.mimeType,
                            removeLabel: s.recordsRemove,
                            onRemove: () => setState(() => _removed.add(a)),
                          ),
                      for (final f in _newFiles)
                        _AttachmentRow(
                          name: f.name,
                          mime: f.mimeType,
                          removeLabel: s.recordsRemove,
                          onRemove: () => setState(() => _newFiles.remove(f)),
                        ),
                    ],
                    actions: [
                      ThinButton(
                        key: const ValueKey('add-file'),
                        label: s.recordsAddFile,
                        icon: Icons.attach_file,
                        onPressed: _addFiles,
                      ),
                      ThinButton(
                        key: const ValueKey('take-photo'),
                        label: s.recordsTakePhoto,
                        icon: Icons.photo_camera_outlined,
                        onPressed: _takePhoto,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

/// Text row that reveals extra fields with a short size animation.
class _MoreDetailsExpander extends StatelessWidget {
  const _MoreDetailsExpander({
    super.key,
    required this.label,
    required this.open,
    required this.onToggle,
    required this.children,
  });

  final String label;
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          expanded: open,
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(Radii.control),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: Space.m),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: MuiedType.label.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: Motion.fast,
                      curve: Motion.curve,
                      child: Icon(Icons.expand_more, color: c.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.fast,
          curve: Motion.curve,
          alignment: AlignmentDirectional.topStart,
          child: open
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: Space.s),
                    ...children,
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _AttachmentsArea extends StatelessWidget {
  const _AttachmentsArea({
    required this.title,
    required this.rows,
    required this.actions,
  });

  final String title;
  final List<Widget> rows;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(Space.l),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.section),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: MuiedType.label.copyWith(
              color: c.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Space.s),
          ...rows,
          const SizedBox(height: Space.s),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: actions),
        ],
      ),
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({
    required this.name,
    required this.mime,
    required this.removeLabel,
    required this.onRemove,
  });

  final String name;
  final String mime;
  final String removeLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: Space.xs),
      child: Row(
        children: [
          Icon(
            isImageMime(mime)
                ? Icons.image_outlined
                : Icons.picture_as_pdf_outlined,
            size: 20,
            color: c.inkMuted,
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MuiedType.label.copyWith(color: c.ink),
            ),
          ),
          IconButton(
            tooltip: removeLabel,
            icon: Icon(Icons.close, size: 18, color: c.inkMuted),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
