import 'package:flutter/material.dart';

import '../../../core/models/enums.dart';
import '../records_strings.dart';

class TypeFilterBar extends StatelessWidget {
  const TypeFilterBar({
    super.key,
    required this.selected,
    required this.onToggle,
    required this.onClear,
  });

  final Set<RecordType> selected;
  final ValueChanged<RecordType> onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = RecordsStrings.of(context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilterChip(
              key: const ValueKey('type-chip-all'),
              label: Text(s.all),
              selected: selected.isEmpty,
              onSelected: (_) => onClear(),
            ),
          ),
          for (final t in RecordType.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilterChip(
                key: ValueKey('type-chip-${t.name}'),
                label: Text(s.typeLabel(t)),
                selected: selected.contains(t),
                onSelected: (_) => onToggle(t),
              ),
            ),
        ],
      ),
    );
  }
}
