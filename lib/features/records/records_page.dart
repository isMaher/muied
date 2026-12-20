import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../ui/tokens.dart';
import 'records_controller.dart';
import 'records_strings.dart';
import 'widgets/record_tile.dart';
import 'widgets/records_ui.dart';

/// The `/records` tab: search, segmented type filter, month-grouped list.
class RecordsPage extends ConsumerWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = RecordsStrings.of(context);
    final total = ref.watch(allRecordsCountProvider).value;
    final records = ref.watch(filteredRecordsProvider);
    final types = ref.watch(recordTypesProvider);
    final query = ref.watch(recordQueryProvider);
    final isEmpty = total == 0;

    void add() => context.push('/records/new');

    return RecordsCompactHeader(
      title: s.title,
      bottom: isEmpty || total == null
          ? null
          : RecordsBottomActionBar(children: [
              ThinButton(
                key: const ValueKey('records-add'),
                label: s.add,
                kind: ThinButtonKind.primary,
                onPressed: add,
              ),
            ]),
      body: isEmpty
          ? RecordsEmptyState(
              title: s.emptyTitle,
              body: s.emptyBody,
              actionLabel: s.add,
              actionKey: const ValueKey('records-empty-add'),
              onAction: add,
            )
          : Column(
              children: [
                _SearchAndFilter(
                  types: types,
                  onQuery: ref.read(recordQueryProvider.notifier).set,
                  onType: (t) {
                    final n = ref.read(recordTypesProvider.notifier);
                    if (t == null) {
                      n.clear();
                    } else if (types.length == 1 && types.contains(t)) {
                      n.clear();
                    } else {
                      n.clear();
                      n.toggle(t);
                    }
                  },
                ),
                Expanded(
                  child: records.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => Center(
                      key: const ValueKey('records-error'),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.xl),
                        child: Text(s.loadError,
                            textAlign: TextAlign.center,
                            style: MuiedType.body
                                .copyWith(color: MuiedColors.of(context).inkMuted)),
                      ),
                    ),
                    data: (list) => list.isEmpty
                        ? RecordsEmptyState(
                            title: s.noMatches,
                            body: s.noMatchesBody,
                            actionLabel: query.isEmpty && types.isEmpty
                                ? null
                                : s.clearFilters,
                            actionKey: const ValueKey('records-clear'),
                            onAction: () {
                              ref.read(recordTypesProvider.notifier).clear();
                            },
                          )
                        : _MonthGroupedList(
                            records: list,
                            onOpen: (r) => context.push('/records/${r.id}'),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SearchAndFilter extends StatelessWidget {
  const _SearchAndFilter({
    required this.types,
    required this.onQuery,
    required this.onType,
  });

  final Set<RecordType> types;
  final ValueChanged<String> onQuery;
  final ValueChanged<RecordType?> onType;

  @override
  Widget build(BuildContext context) {
    final s = RecordsStrings.of(context);
    final c = MuiedColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
          Space.screen, Space.xl, Space.screen, Space.s),
      child: Column(
        children: [
          TextField(
            key: const ValueKey('records-search'),
            onChanged: onQuery,
            style: MuiedType.body.copyWith(color: c.ink),
            decoration: recordsFieldDecoration(c).copyWith(
              hintText: s.searchHint,
              hintStyle: MuiedType.body.copyWith(color: c.inkMuted),
              prefixIcon: Icon(Icons.search, color: c.inkMuted, size: 20),
              contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: Space.l, vertical: Space.m + 2),
            ),
          ),
          const SizedBox(height: Space.m),
          RecordsSegmentedRow<RecordType?>(
            segments: [
              (null, s.all, const ValueKey('type-chip-all')),
              for (final t in RecordType.values)
                (t, s.typeLabel(t), ValueKey('type-chip-${t.name}')),
            ],
            isSelected: (t) => t == null ? types.isEmpty : types.contains(t),
            onTap: onType,
          ),
        ],
      ),
    );
  }
}

class _MonthGroupedList extends StatelessWidget {
  const _MonthGroupedList({required this.records, required this.onOpen});

  final List<Record> records;
  final ValueChanged<Record> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = RecordsStrings.of(context);
    final c = MuiedColors.of(context);
    final groups = <(DateTime, List<Record>)>[];
    for (final r in records) {
      final m = DateTime(r.date.year, r.date.month);
      if (groups.isNotEmpty && groups.last.$1 == m) {
        groups.last.$2.add(r);
      } else {
        groups.add((m, [r]));
      }
    }
    return CustomScrollView(
      slivers: [
        for (final (month, items) in groups)
          SliverMainAxisGroup(slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _MonthHeaderDelegate(
                label: s.formatMonth(month),
                color: c.background,
                textColor: c.inkMuted,
                lineColor: c.line,
              ),
            ),
            SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 1,
                color: c.line,
                indent: Space.screen + 40 + Space.m,
                endIndent: Space.screen,
              ),
              itemBuilder: (_, i) =>
                  RecordTile(record: items[i], onTap: () => onOpen(items[i])),
            ),
          ]),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
      ],
    );
  }
}

class _MonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MonthHeaderDelegate({
    required this.label,
    required this.color,
    required this.textColor,
    required this.lineColor,
  });

  final String label;
  final Color color, textColor, lineColor;

  @override
  double get minExtent => 36;
  @override
  double get maxExtent => 36;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return Container(
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.screen),
      decoration: BoxDecoration(
        color: color,
        border: overlaps ? Border(bottom: BorderSide(color: lineColor)) : null,
      ),
      child: Text(label,
          style: MuiedType.label
              .copyWith(color: textColor, fontWeight: FontWeight.w600)),
    );
  }

  @override
  bool shouldRebuild(_MonthHeaderDelegate o) =>
      o.label != label || o.color != color || o.textColor != textColor;
}
