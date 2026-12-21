import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/time/now.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../feedback/star_prompt.dart';
import '../history/adherence.dart';
import '../history/history_providers.dart' show historyRepositoryProvider;
import '../home/home_data.dart';
import '../more/more_kit.dart';
import '../records/data/attachment_store.dart';
import '../records/data/records_repository.dart';
import '../records/record_type_label.dart';
import '../reminders/data/medicines_repository.dart';
import 'pdf_builder.dart';
import 'pdf_photos.dart';

typedef HealthPdfBuilder = Future<Uint8List> Function(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required Locale locale,
  HealthPdfExtras extras,
});

/// Gathers the optional PDF content for [records]. Overridable in tests.
typedef ShareExtrasLoader = Future<HealthPdfExtras> Function(
  List<Record> records, {
  required bool photos,
  required bool adherence,
});

final shareExtrasLoaderProvider = Provider<ShareExtrasLoader>(
  (ref) => (records, {required photos, required adherence}) async {
    if (!photos && !adherence) return const HealthPdfExtras();
    var media = (
      photos: const <int, List<PdfPhoto>>{},
      files: const <int, List<String>>{},
    );
    if (photos && records.isNotEmpty) {
      final db = ref.read(appDatabaseProvider);
      final ids = records.map((r) => r.id).toList();
      final rows =
          await (db.select(db.attachments)
                ..where((a) => a.recordId.isIn(ids))
                ..orderBy([(a) => OrderingTerm.asc(a.id)]))
              .get();
      media = await collectPdfAttachments(
        rows,
        ref.read(attachmentStoreProvider),
      );
    }
    List<PdfAdherenceRow>? table;
    if (adherence) {
      final now = ref.read(clockProvider)().toLocal();
      final from = DateTime(
        now.year,
        now.month,
        now.day - (pdfAdherenceDays - 1),
      );
      final to = DateTime(now.year, now.month, now.day + 1);
      final repo = ref.read(historyRepositoryProvider);
      final meds = await repo.watchMedicines().first;
      final logs = await repo.watchLogsBetween(from, to).first;
      table = pdfAdherenceRows(
        adherenceSummary(
          medicines: meds,
          logs: logs,
          now: now,
          days: pdfAdherenceDays,
        ),
      );
    }
    return HealthPdfExtras(
      photos: media.photos,
      files: media.files,
      adherence: table,
    );
  },
);

/// Both overridable in tests.
final healthPdfBuilderProvider = Provider<HealthPdfBuilder>(
  (ref) => buildHealthPdf,
);
final pdfSharerProvider = Provider<Future<void> Function(Uint8List, String)>(
  (ref) =>
      (bytes, name) => Printing.sharePdf(bytes: bytes, filename: name),
);

/// File name of the shared summary.
const sharedPdfName = 'mouid-summary.pdf';

/// Deletes the plain copy of the shared PDF that the share sheet needs.
/// Overridable in tests.
final sharedPdfCleanerProvider = Provider<Future<void> Function(String name)>(
  (ref) => clearSharedPdfCopies,
);

/// `printing` writes the PDF to `<cache>/share/<name>` on Android and
/// `<tmp>/<name>` on iOS, and never removes it. The receiving app may still
/// be reading it right after the share sheet opens, so this runs when the
/// page closes and before the next share, not straight after sharing.
Future<void> clearSharedPdfCopies(String name) async {
  final candidates = <File>[
    if (Platform.isAndroid)
      File(p.join((await getTemporaryDirectory()).path, 'share', name)),
    if (Platform.isIOS) File(p.join(Directory.systemTemp.path, name)),
  ];
  for (final f in candidates) {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}

final _allRecordsProvider = StreamProvider<List<Record>>(
  (ref) => ref.watch(recordsRepositoryProvider).watchAll(),
);
final _activeMedicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref
      .watch(medicinesRepositoryProvider)
      .watchActive(ref.watch(todayProvider)),
);

class SharePage extends ConsumerStatefulWidget {
  const SharePage({super.key});

  @override
  ConsumerState<SharePage> createState() => _SharePageState();
}

class _SharePageState extends ConsumerState<SharePage> {
  /// Ids the user unchecked; new records default to checked.
  final Set<int> _excluded = {};
  bool _busy = false;
  bool _includePhotos = false;
  bool _includeAdherence = false;
  late final Future<void> Function(String) _cleanShared;

  @override
  void initState() {
    super.initState();
    _cleanShared = ref.read(sharedPdfCleanerProvider);
  }

  @override
  void dispose() {
    _cleanShared(sharedPdfName);
    super.dispose();
  }

  Future<void> _share(List<Record> all) async {
    final s = context.l10n;
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final profile = ref.read(homeProfileProvider).value;
      final meds = ref.read(_activeMedicinesProvider).value ?? const [];
      final chosen = all.where((r) => !_excluded.contains(r.id)).toList();
      await _cleanShared(sharedPdfName);
      final extras = await ref.read(shareExtrasLoaderProvider)(
        chosen,
        photos: _includePhotos,
        adherence: _includeAdherence,
      );
      final bytes = await ref.read(healthPdfBuilderProvider)(
        profile,
        chosen,
        meds,
        locale: locale,
        extras: extras,
      );
      await ref.read(pdfSharerProvider)(bytes, sharedPdfName);
      if (mounted) {
        await ref
            .read(starPromptProvider)
            .moment(context, StarMoment.pdfShared, ref.read(clockProvider)());
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.shareFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.yMMMd(lang);
    final records = ref.watch(_allRecordsProvider).value ?? const <Record>[];
    final meds =
        ref.watch(_activeMedicinesProvider).value ?? const <Medicine>[];
    final selected = records.where((r) => !_excluded.contains(r.id)).length;
    final largeText = _largeText(context);

    Widget action(String label, VoidCallback onTap) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 32),
        padding: const EdgeInsetsDirectional.only(end: Space.l),
        foregroundColor: c.primary,
        textStyle: MuiedType.label.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );

    return KitPage(
      title: s.shareTitle,
      bottomBar: KitBottomBar(
        children: [
          KitPrimaryButton(
            key: const Key('createPdfButton'),
            label: s.shareShare,
            icon: Icons.picture_as_pdf_outlined,
            onPressed: _busy ? null : () => _share(records),
          ),
        ],
      ),
      child: KitList(
        children: [
          Text(s.shareIntro, style: MuiedType.body.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.xxl),
          KitGroup(
            title: s.shareAlwaysIncluded,
            children: [
              KitRow(
                icon: Icons.person_outline,
                title: s.shareProfileRow,
                subtitle: s.shareProfileRowHint,
                trailing: Icon(Icons.check, size: 20, color: c.success),
              ),
              KitRow(
                icon: Icons.medication_outlined,
                title: s.shareMedicinesRow,
                subtitle: s.shareMedicinesCount(meds.length),
                trailing: Icon(Icons.check, size: 20, color: c.success),
              ),
            ],
          ),
          KitGroup(
            title: s.shareOptional,
            children: [
              _OptionRow(
                key: const Key('includePhotos'),
                icon: Icons.photo_outlined,
                title: s.shareIncludePhotos,
                subtitle: s.shareIncludePhotosHint,
                value: _includePhotos,
                onChanged: (v) => setState(() => _includePhotos = v),
              ),
              _OptionRow(
                key: const Key('includeAdherence'),
                icon: Icons.fact_check_outlined,
                title: s.shareIncludeAdherence,
                subtitle: s.shareIncludeAdherenceHint,
                value: _includeAdherence,
                onChanged: (v) => setState(() => _includeAdherence = v),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Space.xs,
              bottom: Space.s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  records.isEmpty
                      ? s.shareRecordsSection
                      : '${s.shareRecordsSection} · ${s.shareSelectedCount(selected, records.length)}',
                  maxLines: largeText ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: MuiedType.label.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (records.isNotEmpty)
                  Wrap(
                    children: [
                      action(s.shareSelectAll, () => setState(_excluded.clear)),
                      action(
                        s.shareSelectNone,
                        () => setState(
                          () => _excluded.addAll(records.map((r) => r.id)),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (records.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: Space.xxl,
              ),
              child: Center(
                child: Text(
                  s.shareNoRecords,
                  style: MuiedType.body.copyWith(color: c.inkMuted),
                ),
              ),
            )
          else
            KitGroup(
              children: [
                for (final r in records)
                  _RecordToggleRow(
                    key: ValueKey('share-record-${r.id}'),
                    title: r.title,
                    meta: '${s.recordType(r.type)} · ${fmt.format(r.date)}',
                    checked: !_excluded.contains(r.id),
                    onTap: () => setState(
                      () => _excluded.contains(r.id)
                          ? _excluded.remove(r.id)
                          : _excluded.add(r.id),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Text is scaled past 130%: let titles wrap instead of cutting them.
bool _largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;

/// A checkbox option; the whole row toggles it.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return MergeSemantics(
      child: KitRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        onTap: () => onChanged(!value),
        trailing: Checkbox(
          value: value,
          activeColor: c.primary,
          onChanged: (v) => onChanged(v ?? false),
        ),
      ),
    );
  }
}

/// A record in the preview list with a round check at the end.
class _RecordToggleRow extends StatelessWidget {
  const _RecordToggleRow({
    super.key,
    required this.title,
    required this.meta,
    required this.checked,
    required this.onTap,
  });
  final String title, meta;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final largeText = _largeText(context);
    return Semantics(
      container: true,
      checked: checked,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: Space.l,
              vertical: Space.m,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: largeText ? 3 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: checked ? c.ink : c.inkMuted,
                        ),
                      ),
                      Text(
                        meta,
                        maxLines: largeText ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.label.copyWith(
                          color: c.inkMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m),
                AnimatedContainer(
                  duration: Motion.fast,
                  curve: Motion.curve,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: checked ? c.primary : Colors.transparent,
                    border: Border.all(
                      color: checked ? c.primary : c.line,
                      width: 1.5,
                    ),
                  ),
                  child: checked
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
