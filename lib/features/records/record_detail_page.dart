import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import 'data/attachment_picker.dart';
import 'data/attachment_store.dart';
import 'records_controller.dart';
import 'records_strings.dart';
import 'widgets/record_tile.dart';

class RecordDetailPage extends ConsumerWidget {
  const RecordDetailPage({super.key, required this.recordId});

  final int recordId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final s = RecordsStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteTitle),
        content: Text(s.deleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          TextButton(
            key: const ValueKey('confirm-delete'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.delete,
                style: TextStyle(
                    color: Theme.of(ctx).colorScheme.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(recordsControllerProvider.notifier).deleteRecord(recordId);
    if (context.mounted) context.pop();
  }

  Future<void> _preview(
      BuildContext context, WidgetRef ref, Attachment a) async {
    final store = ref.read(attachmentStoreProvider);
    final file = await store.resolve(a.filePath);
    if (!context.mounted) return;
    final s = RecordsStrings.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        key: const ValueKey('image-preview'),
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      Center(child: Text(s.imageUnavailable)),
                ),
              ),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: SafeArea(
                child: IconButton(
                  tooltip: s.close,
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
    final s = RecordsStrings.of(context);
    final record = ref.watch(recordProvider(recordId));
    final attachments =
        ref.watch(recordAttachmentsProvider(recordId)).value ?? const [];
    final r = record.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(r?.title ?? s.title, overflow: TextOverflow.ellipsis),
        actions: r == null
            ? null
            : [
                IconButton(
                  key: const ValueKey('edit-record'),
                  tooltip: s.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/records/$recordId/edit'),
                ),
                IconButton(
                  key: const ValueKey('delete-record'),
                  tooltip: s.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(context, ref),
                ),
              ],
      ),
      body: record.isLoading && r == null
          ? const Center(child: CircularProgressIndicator())
          : r == null
              ? Center(child: Text(s.notFound))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Icon(recordTypeIcon(r.type)),
                        const SizedBox(width: 8),
                        Text(s.typeLabel(r.type),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        Text('· ${s.formatDate(r.date)}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    for (final (label, value) in [
                      (s.specialty, r.specialty),
                      (s.doctor, r.doctor),
                      (s.hospital, r.hospital),
                      (s.complaint, r.complaint),
                      (s.investigations, r.investigations),
                      (s.diagnosis, r.diagnosis),
                      (s.medication, r.medication),
                      (s.notes, r.notes),
                    ])
                      if (value != null && value.trim().isNotEmpty)
                        _Field(label: label, value: value),
                    const SizedBox(height: 16),
                    Text(s.attachments,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    if (attachments.isEmpty) Text(s.noAttachments),
                    for (final a in attachments)
                      ListTile(
                        key: ValueKey('attachment-${a.id}'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(isImageMime(a.mimeType)
                            ? Icons.image_outlined
                            : Icons.picture_as_pdf_outlined),
                        title: Text(a.originalName,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: isImageMime(a.mimeType)
                            ? () => _preview(context, ref, a)
                            : null,
                      ),
                  ],
                ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
    );
  }
}
