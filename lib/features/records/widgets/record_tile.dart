import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/time/hijri.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/tokens.dart';
import '../record_dates.dart';
import '../record_type_label.dart';
import 'records_ui.dart';

export 'records_ui.dart' show recordTypeIcon;

/// List tile: type glyph, 600 title, one-line secondary text, date at the end.
class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.record, required this.onTap});

  final Record record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final sub = [
      s.recordType(record.type),
      if (record.hospital.trim().isNotEmpty)
        record.hospital.trim()
      else if (record.doctor.trim().isNotEmpty)
        record.doctor.trim(),
    ].join(' · ');
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        key: ValueKey('record-${record.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: Space.screen,
            vertical: Space.m,
          ),
          child: Row(
            children: [
              RecordTypeGlyph(type: record.type),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.body.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MuiedType.label.copyWith(
                        color: c.inkMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Consumer(
                builder: (context, ref, _) => Text(
                  dateWithHijri(
                    context,
                    ref,
                    record.date,
                    s.formatShort(record.date),
                    withYear: false,
                  ),
                  style: MuiedType.caption.copyWith(color: c.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
