import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/history/adherence.dart';
import 'package:mouid/features/records/data/attachment_store.dart';
import 'package:mouid/features/share/pdf_builder.dart';
import 'package:mouid/features/share/pdf_photos.dart';
import 'package:mouid/l10n/l10n.dart';

Future<Uint8List> png(int w, int h) async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF3366AA),
  );
  final img = await rec.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

Record rec(int id, String title) => Record(
  id: id,
  type: RecordType.lab,
  title: title,
  date: DateTime(2026, 6, 1),
  hospital: '',
  doctor: '',
  notes: '',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Medicine med(int id, String name) => Medicine(
  id: id,
  name: name,
  dose: '',
  form: '',
  timesOfDay: const ['08:00', '20:00'],
  startDate: DateTime(2026, 1, 1),
  notes: '',
  active: true,
  scheduleType: ScheduleType.daily,
  pillsPerDose: 1,
  refillAt: 7,
);

class _FakeStore implements AttachmentStore {
  _FakeStore(this.dir);
  final Directory dir;
  @override
  Future<Uint8List> readBytes(String relativePath) =>
      File('${dir.path}/$relativePath').readAsBytes();
  @override
  Future<File> openTemp(String relativePath, String name) async =>
      File('${dir.path}/$relativePath');
  @override
  Future<void> releaseTemp(File file) async {}
  @override
  Future<void> delete(String relativePath) async {}
  @override
  Future<String> importFile(String sourcePath, String originalName) async => '';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ByteData naskh, sans;
  setUpAll(() async {
    naskh = await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf');
    sans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
  });

  Future<(int pages, int size)> build(
    String lang, {
    HealthPdfExtras extras = const HealthPdfExtras(),
  }) async {
    final doc = await composeHealthPdf(
      null,
      [rec(1, lang == 'ar' ? 'تحليل دم' : 'Blood test')],
      const [],
      languageCode: lang,
      naskh: naskh,
      sans: sans,
      now: DateTime(2026, 12, 20),
      extras: extras,
    );
    final bytes = await doc.save();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    return (doc.document.pdfPageList.pages.length, bytes.length);
  }

  test(
    'large photos are scaled to 1200px; small JPEG/PNG pass through',
    () async {
      final big = await preparePdfPhoto(await png(2400, 1200));
      expect(big!.width, 1200);
      expect(big.height, 600);
      expect(big.bytes.length, 1200 * 600 * 4);

      final small = await png(300, 200);
      final kept = await preparePdfPhoto(small);
      expect(kept!.width, isNull);
      expect(kept.bytes, same(small));

      expect(await preparePdfPhoto(Uint8List.fromList([1, 2, 3])), isNull);
    },
  );

  test(
    'attachments: images become photos, PDFs and unreadable files names',
    () async {
      final dir = await Directory.systemTemp.createTemp('pdf_upgrades');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/a.png').writeAsBytes([1]);
      final out = await collectPdfAttachments(
        const [
          Attachment(
            id: 1,
            recordId: 7,
            filePath: 'a.png',
            mimeType: 'image/png',
            originalName: 'scan.png',
          ),
          Attachment(
            id: 2,
            recordId: 7,
            filePath: 'b.pdf',
            mimeType: 'application/pdf',
            originalName: 'تقرير.pdf',
          ),
          Attachment(
            id: 3,
            recordId: 8,
            filePath: 'missing.jpg',
            mimeType: '',
            originalName: '',
          ),
        ],
        _FakeStore(dir),
        prepare: (b) async => PdfPhoto.encoded(b),
      );
      expect(out.photos.keys, [7]);
      expect(out.photos[7], hasLength(1));
      expect(out.files, {
        7: ['تقرير.pdf'],
        8: ['missing.jpg'],
      });
    },
  );

  test('adherence rows: medicine, taken / due and rounded percent', () {
    final summary = adherenceSummary(
      medicines: [med(1, 'Metformin'), med(2, 'Aspirin')],
      logs: [
        DoseLog(
          id: 1,
          medicineId: 1,
          scheduledAt: DateTime(2026, 12, 20, 8),
          takenAt: DateTime(2026, 12, 20, 8, 5),
        ),
      ],
      now: DateTime(2026, 12, 20, 12),
      days: pdfAdherenceDays,
    );
    final rows = pdfAdherenceRows(summary);
    expect(rows.map((r) => r.medicine), ['Aspirin', 'Metformin']);
    // 29 full days x 2 + today's 08:00.
    expect(rows.last.due, 59);
    expect(rows.last.taken, 1);
    expect(rows.last.percent, 2);
    expect(rows.first.percent, 0);
    expect(const PdfAdherenceRow('x', 0, 0).percent, 0);
    expect(const PdfAdherenceRow('x', 2, 3).percent, 67);
  });

  for (final lang in ['en', 'ar']) {
    test('pdf with and without each option ($lang)', () async {
      final base = await build(lang);
      expect(base.$1, 1);

      final photo = await preparePdfPhoto(await png(1600, 1600));
      final small = await preparePdfPhoto(await png(400, 300));
      final withPhotos = await build(
        lang,
        extras: HealthPdfExtras(
          photos: {
            1: [photo!, small!, photo, photo, photo, photo],
          },
          files: {
            1: ['report.pdf'],
          },
        ),
      );
      // Three rows of photos push the summary onto more pages.
      expect(withPhotos.$1, greaterThan(base.$1));
      expect(withPhotos.$2, greaterThan(base.$2));

      final withTable = await build(
        lang,
        extras: HealthPdfExtras(
          adherence: [
            PdfAdherenceRow(lang == 'ar' ? 'ميتفورمين' : 'Metformin', 50, 60),
            const PdfAdherenceRow('Aspirin', 30, 30),
          ],
        ),
      );
      expect(withTable.$2, greaterThan(base.$2));

      final emptyTable = await build(
        lang,
        extras: const HealthPdfExtras(adherence: []),
      );
      expect(emptyTable.$1, 1);
    });
  }

  test('extras cross into the layout isolate', () async {
    final photo = await preparePdfPhoto(await png(2000, 1000));
    final bytes = await buildHealthPdf(
      null,
      [rec(1, 'Scan')],
      const [],
      locale: const ui.Locale('ar'),
      extras: HealthPdfExtras(
        photos: {
          1: [photo!],
        },
        adherence: const [PdfAdherenceRow('دواء', 1, 2)],
      ),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('option strings exist in both languages', () {
    final en = lookupAppLocalizations(const ui.Locale('en'));
    final ar = lookupAppLocalizations(const ui.Locale('ar'));
    expect(en.shareIncludePhotos, 'Include photos');
    expect(
      en.shareIncludeAdherence,
      'Include medicine adherence (last 30 days)',
    );
    expect(ar.shareIncludePhotos, isNot(en.shareIncludePhotos));
    expect(ar.shareAdherenceTitle(30), contains('30'));
    expect(muiedRepoUrl, 'https://github.com/isMaher/muied');
  });
}
