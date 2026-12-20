import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/db/providers.dart';
import 'data/attachment_picker.dart';
import 'records_controller.dart';
import 'records_strings.dart';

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

  @override
  void initState() {
    super.initState();
    final id = widget.recordId;
    if (id != null) {
      _loading = true;
      _load(id);
    } else {
      _date = DateTime.now();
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
        _moreOpen = [r.complaint, r.investigations, r.diagnosis, r.medication]
            .any((v) => v != null && v.isNotEmpty);
        _type = r.type;
        _date = r.date;
      }
      _existing = atts;
      _loading = false;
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
    final id = await ref.read(recordsControllerProvider.notifier).save(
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

  Widget _field(String key, TextEditingController c, String label,
      {int minLines = 1, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 16),
      child: TextFormField(
        key: ValueKey(key),
        controller: c,
        minLines: minLines,
        maxLines: maxLines,
        textInputAction:
            maxLines == 1 ? TextInputAction.next : TextInputAction.newline,
        decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: maxLines > 1,
            border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = RecordsStrings.of(context);
    final editing = widget.recordId != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? s.editRecord : s.newRecord)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    key: const ValueKey('field-title'),
                    controller: _title,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                        labelText: '${s.recordTitle} *',
                        border: const OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? s.requiredField
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<RecordType>(
                    key: const ValueKey('field-type'),
                    initialValue: _type,
                    decoration: InputDecoration(
                        labelText: s.type, border: const OutlineInputBorder()),
                    items: [
                      for (final t in RecordType.values)
                        DropdownMenuItem(value: t, child: Text(s.typeLabel(t))),
                    ],
                    onChanged: (v) => setState(() => _type = v ?? _type),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    key: const ValueKey('field-date'),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: s.date,
                        border: const OutlineInputBorder(),
                        errorText: _dateError ? s.requiredField : null,
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(_date == null ? '' : s.formatDate(_date!)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _field('field-specialty', _specialty, s.specialty),
                  _field('field-doctor', _doctor, s.doctor),
                  _field('field-hospital', _hospital, s.hospital),
                  _field('field-notes', _notes, s.notes,
                      minLines: 3, maxLines: 6),
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const ValueKey('more-details'),
                      tilePadding: EdgeInsets.zero,
                      initiallyExpanded: _moreOpen,
                      title: Text(s.moreDetails,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      childrenPadding:
                          const EdgeInsetsDirectional.only(top: 8),
                      children: [
                        _field('field-complaint', _complaint, s.complaint,
                            minLines: 2, maxLines: 4),
                        _field('field-investigations', _investigations,
                            s.investigations,
                            minLines: 2, maxLines: 4),
                        _field('field-diagnosis', _diagnosis, s.diagnosis,
                            minLines: 2, maxLines: 4),
                        _field('field-medication', _medication, s.medication,
                            minLines: 2, maxLines: 4),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(s.attachments,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  for (final a in _existing)
                    if (!_removed.contains(a))
                      _AttachmentRow(
                        name: a.originalName,
                        mime: a.mimeType,
                        removeLabel: s.remove,
                        onRemove: () => setState(() => _removed.add(a)),
                      ),
                  for (final f in _newFiles)
                    _AttachmentRow(
                      name: f.name,
                      mime: f.mimeType,
                      removeLabel: s.remove,
                      onRemove: () => setState(() => _newFiles.remove(f)),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('add-file'),
                        onPressed: _addFiles,
                        icon: const Icon(Icons.attach_file),
                        label: Text(s.addFile),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('take-photo'),
                        onPressed: _takePhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(s.takePhoto),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const ValueKey('cancel-record'),
                          onPressed: _saving ? null : () => context.pop(),
                          child: Text(s.cancel),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonal(
                          key: const ValueKey('remind-record'),
                          onPressed: _saving ? null : _saveAndRemind,
                          style: FilledButton.styleFrom(elevation: 0),
                          child: Text(s.remind),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey('save-record'),
                          onPressed: _saving ? null : _save,
                          style: FilledButton.styleFrom(elevation: 0),
                          child: Text(s.save),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(isImageMime(mime)
          ? Icons.image_outlined
          : Icons.picture_as_pdf_outlined),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: removeLabel,
        icon: const Icon(Icons.close),
        onPressed: onRemove,
      ),
    );
  }
}
