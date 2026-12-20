import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'records_controller.dart';
import 'records_strings.dart';
import 'widgets/record_tile.dart';
import 'widgets/type_filter_bar.dart';

/// The `/records` tab: search, type filter chips and the list.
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

    return Scaffold(
      appBar: AppBar(title: Text(s.title)),
      floatingActionButton: isEmpty || total == null
          ? null
          : FloatingActionButton.extended(
              onPressed: add,
              elevation: 0,
              focusElevation: 0,
              hoverElevation: 0,
              highlightElevation: 0,
              icon: const Icon(Icons.add),
              label: Text(s.add,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
      body: isEmpty
          ? _Empty(strings: s, onAdd: add)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                  child: TextField(
                    key: const ValueKey('records-search'),
                    onChanged: ref.read(recordQueryProvider.notifier).set,
                    decoration: InputDecoration(
                      hintText: s.searchHint,
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(28))),
                      isDense: true,
                    ),
                  ),
                ),
                TypeFilterBar(
                  selected: types,
                  onToggle: ref.read(recordTypesProvider.notifier).toggle,
                  onClear: ref.read(recordTypesProvider.notifier).clear,
                ),
                Expanded(
                  child: records.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('$e')),
                    data: (list) => list.isEmpty
                        ? Center(
                            child: Text(
                              query.isEmpty && types.isEmpty
                                  ? s.emptyTitle
                                  : s.noMatches,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsetsDirectional.only(
                                bottom: 88),
                            itemCount: list.length,
                            itemBuilder: (_, i) => RecordTile(
                              record: list[i],
                              onTap: () =>
                                  context.push('/records/${list[i].id}'),
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.strings, required this.onAdd});

  final RecordsStrings strings;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open_outlined, size: 56, color: scheme.primary),
            const SizedBox(height: 16),
            Text(strings.emptyTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(strings.emptyBody, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('records-empty-add'),
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(strings.add),
              style: FilledButton.styleFrom(elevation: 0),
            ),
          ],
        ),
      ),
    );
  }
}
