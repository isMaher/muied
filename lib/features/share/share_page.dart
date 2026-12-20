import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../home/home_data.dart';
import 'pdf_builder.dart';
import 'share_strings.dart';

typedef HealthPdfBuilder = Future<Uint8List> Function(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required Locale locale,
});

/// Both overridable in tests.
final healthPdfBuilderProvider =
    Provider<HealthPdfBuilder>((ref) => buildHealthPdf);
final pdfSharerProvider = Provider<Future<void> Function(Uint8List, String)>(
    (ref) => (bytes, name) => Printing.sharePdf(bytes: bytes, filename: name));

final _allRecordsProvider = StreamProvider<List<Record>>(
    (ref) => ref.watch(recordsRepositoryProvider).watchAll());
final _activeMedicinesProvider = StreamProvider<List<Medicine>>((ref) => ref
    .watch(medicinesRepositoryProvider)
    .watchActive(ref.watch(homeClockProvider)()));

class SharePage extends ConsumerStatefulWidget {
  const SharePage({super.key});

  @override
  ConsumerState<SharePage> createState() => _SharePageState();
}

class _SharePageState extends ConsumerState<SharePage> {
  /// Ids the user unchecked; new records default to checked.
  final Set<int> _excluded = {};
  bool _busy = false;

  Future<void> _share(List<Record> all) async {
    final s = ShareStrings.of(context);
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final profile = ref.read(homeProfileProvider).value;
      final meds = ref.read(_activeMedicinesProvider).value ?? const [];
      final chosen = all.where((r) => !_excluded.contains(r.id)).toList();
      final bytes = await ref
          .read(healthPdfBuilderProvider)(profile, chosen, meds, locale: locale);
      await ref.read(pdfSharerProvider)(bytes, 'mouid-summary.pdf');
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ShareStrings.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.yMMMd(lang);
    final records = ref.watch(_allRecordsProvider).value ?? const <Record>[];

    return Scaffold(
      appBar: AppBar(title: Text(s.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
            child: Text(s.intro),
          ),
          if (records.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
                child: Wrap(
                  children: [
                    TextButton(
                        onPressed: () => setState(_excluded.clear),
                        child: Text(s.selectAll)),
                    TextButton(
                        onPressed: () => setState(() =>
                            _excluded.addAll(records.map((r) => r.id))),
                        child: Text(s.selectNone)),
                  ],
                ),
              ),
            ),
          Expanded(
            child: records.isEmpty
                ? Center(child: Text(s.noRecords))
                : ListView(
                    children: [
                      for (final r in records)
                        CheckboxListTile(
                          key: ValueKey('share-record-${r.id}'),
                          value: !_excluded.contains(r.id),
                          onChanged: (v) => setState(() =>
                              v == true ? _excluded.remove(r.id) : _excluded.add(r.id)),
                          title: Text(r.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                              '${s.recordType(r.type)} · ${fmt.format(r.date)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(elevation: 0),
                  onPressed: _busy ? null : () => _share(records),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(s.share, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
