import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/time/hijri.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import 'data/attachment_picker.dart';
import 'data/attachment_store.dart';
import 'record_dates.dart';
import 'record_type_label.dart';
import 'records_controller.dart';
import 'widgets/records_ui.dart';

class RecordDetailPage extends ConsumerWidget {
  const RecordDetailPage({super.key, required this.recordId});

  final int recordId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.section),
        ),
        title: Text(
          s.recordsDeleteTitle,
          style: MuiedType.headline.copyWith(color: c.ink),
        ),
        content: Text(
          s.recordsDeleteBody,
          style: MuiedType.body.copyWith(color: c.inkMuted),
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(
          Space.xl,
          0,
          Space.xl,
          Space.l,
        ),
        actions: [
          ThinButton(
            label: s.recordsCancel,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ThinButton(
            key: const ValueKey('confirm-delete'),
            label: s.recordsDelete,
            kind: ThinButtonKind.primary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(recordsControllerProvider.notifier).deleteRecord(recordId);
    if (context.mounted) context.pop();
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Attachment a) async {
    if (isImageMime(a.mimeType)) return _preview(context, ref, a);
    final s = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final store = ref.read(attachmentStoreProvider);
    final opener = ref.read(attachmentOpenerProvider);
    final name = a.originalName.isEmpty ? a.filePath : a.originalName;
    try {
      // Stored files are encrypted: decrypt to a temp file for the viewer,
      // then remove it.
      final file = await store.openTemp(a.filePath, name);
      try {
        await opener(file, name);
      } finally {
        await store.releaseTemp(file);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.recordsFileUnavailable)));
    }
  }

  Future<void> _preview(
    BuildContext context,
    WidgetRef ref,
    Attachment a,
  ) async {
    final store = ref.read(attachmentStoreProvider);
    Uint8List bytes;
    try {
      bytes = await store.readBytes(a.filePath);
    } catch (_) {
      // Missing or unreadable: the image's errorBuilder shows the message.
      bytes = Uint8List(0);
    }
    if (!context.mounted) return;
    final s = context.l10n;
    // Decode at screen size (x2 for zoom) instead of full camera resolution.
    final mq = MediaQuery.of(context);
    final cacheWidth = (mq.size.width * mq.devicePixelRatio * 2).round();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        key: const ValueKey('image-preview'),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  key: const ValueKey('image-preview-image'),
                  fit: BoxFit.contain,
                  cacheWidth: cacheWidth > 0 ? cacheWidth : null,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      s.recordsImageUnavailable,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: SafeArea(
                child: IconButton(
                  tooltip: s.recordsClose,
                  color: Colors.white,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final record = ref.watch(recordProvider(recordId));
    final attachments =
        ref.watch(recordAttachmentsProvider(recordId)).value ?? const [];
    final r = record.value;

    final sections = r == null
        ? const <(String, String)>[]
        : [
                (s.recordsComplaint, r.complaint),
                (s.recordsInvestigations, r.investigations),
                (s.recordsDiagnosis, r.diagnosis),
                (s.recordsMedication, r.medication),
                (s.recordsNotes, r.notes),
              ]
              .where((e) => e.$2 != null && e.$2!.trim().isNotEmpty)
              .map((e) => (e.$1, e.$2!.trim()))
              .toList();

    return RecordsCompactHeader(
      title: r == null ? s.recordsTitle : s.recordType(r.type),
      showBack: true,
      actions: r == null
          ? const []
          : [
              PopupMenuButton<String>(
                key: const ValueKey('more-record'),
                tooltip: s.recordsMore,
                icon: const Icon(Icons.more_horiz, color: Colors.white),
                color: c.surface,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.control),
                ),
                onSelected: (_) => _delete(context, ref),
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    key: const ValueKey('delete-record'),
                    value: 'delete',
                    child: Text(
                      s.recordsDelete,
                      style: MuiedType.body.copyWith(
                        color: c.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
      bottom: r == null
          ? null
          : RecordsBottomActionBar(
              children: [
                ThinButton(
                  key: const ValueKey('edit-record'),
                  label: s.recordsEdit,
                  onPressed: () => context.push('/records/$recordId/edit'),
                ),
                ThinButton(
                  key: const ValueKey('detail-remind'),
                  label: s.recordsRemind,
                  kind: ThinButtonKind.primary,
                  onPressed: () => context.push(
                    '/reminders/medicine/new?recordId=$recordId',
                  ),
                ),
              ],
            ),
      body: record.isLoading && r == null
          ? const SizedBox.shrink()
          : r == null
          ? RecordsEmptyState(title: s.recordsNotFound, body: '')
          : ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.screen,
                Space.xxl,
                Space.screen,
                Space.x3,
              ),
              children: [
                _HeroSummary(record: r, strings: s),
                for (final (label, value) in sections)
                  _Section(label: label, child: Text(value)),
                if (attachments.isNotEmpty)
                  _Section(
                    label: s.recordsAttachments,
                    child: _AttachmentGrid(
                      attachments: attachments,
                      onOpen: (a) => _open(context, ref, a),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _HeroSummary extends StatelessWidget {
  const _HeroSummary({required this.record, required this.strings});

  final Record record;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final facts = [
      (strings.recordsSpecialty, record.specialty),
      (strings.recordsDoctor, record.doctor),
      (strings.recordsHospital, record.hospital),
    ].where((e) => e.$2 != null && e.$2!.trim().isNotEmpty).toList();
    return Container(
      padding: const EdgeInsetsDirectional.all(Space.xl),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.section),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RecordTypeGlyph(type: record.type, size: 48),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      style: MuiedType.title.copyWith(color: c.ink),
                    ),
                    Consumer(
                      builder: (context, ref, _) => Text(
                        dateWithHijri(
                          context,
                          ref,
                          record.date,
                          strings.formatDate(record.date),
                        ),
                        style: MuiedType.label.copyWith(
                          color: c.inkMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            Divider(height: 1, color: c.line),
            const SizedBox(height: Space.m),
            for (final (label, value) in facts)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: Space.s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        label,
                        style: MuiedType.label.copyWith(color: c.inkMuted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        value!.trim(),
                        style: MuiedType.label.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: Space.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              label,
              style: MuiedType.label.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: Space.s),
          DefaultTextStyle.merge(
            style: MuiedType.body.copyWith(color: c.ink),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _AttachmentGrid extends StatelessWidget {
  const _AttachmentGrid({required this.attachments, required this.onOpen});

  final List<Attachment> attachments;
  final ValueChanged<Attachment> onOpen;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: Space.m,
      crossAxisSpacing: Space.m,
      childAspectRatio: 0.82,
      children: [
        for (final a in attachments)
          _AttachmentThumb(
            key: ValueKey('attachment-${a.id}'),
            attachment: a,
            onTap: () => onOpen(a),
          ),
      ],
    );
  }
}

class _AttachmentThumb extends ConsumerStatefulWidget {
  const _AttachmentThumb({super.key, required this.attachment, this.onTap});

  final Attachment attachment;
  final VoidCallback? onTap;

  @override
  ConsumerState<_AttachmentThumb> createState() => _AttachmentThumbState();
}

class _AttachmentThumbState extends ConsumerState<_AttachmentThumb> {
  late final Future<Uint8List> _bytes = ref
      .read(attachmentStoreProvider)
      .readBytes(widget.attachment.filePath);

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final a = widget.attachment;
    final isImage = isImageMime(a.mimeType);
    Widget fallback() => Center(
      child: Icon(
        isImage ? Icons.image_outlined : Icons.picture_as_pdf_outlined,
        color: c.inkMuted,
      ),
    );
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(Radii.control),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.control),
              child: ColoredBox(
                color: c.surfaceMuted,
                child: isImage
                    ? FutureBuilder<Uint8List>(
                        future: _bytes,
                        builder: (_, snap) => snap.hasData
                            ? Image.memory(
                                snap.data!,
                                fit: BoxFit.cover,
                                cacheWidth: 300,
                                errorBuilder: (_, _, _) => fallback(),
                              )
                            : fallback(),
                      )
                    : fallback(),
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            a.originalName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MuiedType.caption.copyWith(color: c.inkMuted),
          ),
        ],
      ),
    );
  }
}
