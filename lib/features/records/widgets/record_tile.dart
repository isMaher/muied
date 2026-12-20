import 'package:flutter/material.dart';

import '../../../core/db/database.dart';
import '../../../core/models/enums.dart';
import '../records_strings.dart';

IconData recordTypeIcon(RecordType t) => switch (t) {
      RecordType.visit => Icons.medical_services_outlined,
      RecordType.lab => Icons.science_outlined,
      RecordType.prescription => Icons.receipt_long_outlined,
      RecordType.imaging => Icons.image_search_outlined,
      RecordType.vaccine => Icons.vaccines_outlined,
      RecordType.other => Icons.description_outlined,
    };

class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.record, required this.onTap});

  final Record record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = RecordsStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final sub = [
      s.typeLabel(record.type),
      if (record.hospital.isNotEmpty) record.hospital,
    ].join(' · ');
    return ListTile(
      key: ValueKey('record-${record.id}'),
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        child: Icon(recordTypeIcon(record.type)),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              record.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            s.formatDate(record.date),
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (record.notes.trim().isNotEmpty)
            Text(
              record.notes.trim().replaceAll(RegExp(r'\s+'), ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
