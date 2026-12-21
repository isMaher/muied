import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../l10n/l10n.dart';
import '../history/adherence.dart';
import '../records/record_type_label.dart';

/// Where the QR code in the footer points.
const muiedRepoUrl = 'https://github.com/isMaher/muied';

/// Days covered by the adherence table.
const pdfAdherenceDays = 30;

/// A record photo ready for the PDF: either JPEG/PNG bytes or raw RGBA.
class PdfPhoto {
  const PdfPhoto.encoded(this.bytes) : width = null, height = null;
  const PdfPhoto.raw(this.bytes, int this.width, int this.height);

  final Uint8List bytes;

  /// Set only for raw RGBA pixels.
  final int? width, height;
}

/// One line of the adherence table.
class PdfAdherenceRow {
  const PdfAdherenceRow(this.medicine, this.taken, this.due);
  final String medicine;
  final int taken, due;

  /// Rounded percentage, 0..100.
  int get percent => due == 0 ? 0 : (taken * 100 / due).round();
}

/// Rows for the adherence table, one per medicine with doses due.
List<PdfAdherenceRow> pdfAdherenceRows(AdherenceSummary summary) => [
  for (final m in summary.medicines)
    PdfAdherenceRow(m.medicine.name, m.taken, m.scheduled),
];

/// Optional content picked on the share page. Plain data only, so it can
/// cross into the layout isolate.
class HealthPdfExtras {
  const HealthPdfExtras({
    this.photos = const {},
    this.files = const {},
    this.adherence,
  });

  /// Record id -> photos, already downscaled.
  final Map<int, List<PdfPhoto>> photos;

  /// Record id -> names of attachments that are not shown as images.
  final Map<int, List<String>> files;

  /// Null leaves the adherence section out.
  final List<PdfAdherenceRow>? adherence;
}

/// Builds the one-file health summary a patient can hand to a doctor.
///
/// Fonts load on the calling isolate (rootBundle needs it); layout and
/// encoding run in a short-lived isolate so the UI keeps drawing frames.
Future<Uint8List> buildHealthPdf(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required Locale locale,
  HealthPdfExtras extras = const HealthPdfExtras(),
  DateTime? now,
}) async {
  final naskh = await rootBundle.load(
    'assets/fonts/NotoNaskhArabic-Regular.ttf',
  );
  final sans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
  final lang = locale.languageCode;
  final created = now ?? DateTime.now();
  return Isolate.run(
    () => layoutHealthPdf(
      profile,
      records,
      activeMedicines,
      languageCode: lang,
      naskh: naskh,
      sans: sans,
      now: created,
      extras: extras,
    ),
  );
}

/// Lays out and encodes the PDF. Pure: safe to run in any isolate.
Future<Uint8List> layoutHealthPdf(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required String languageCode,
  required ByteData naskh,
  required ByteData sans,
  required DateTime now,
  HealthPdfExtras extras = const HealthPdfExtras(),
}) async {
  final doc = await composeHealthPdf(
    profile,
    records,
    activeMedicines,
    languageCode: languageCode,
    naskh: naskh,
    sans: sans,
    now: now,
    extras: extras,
  );
  return doc.save();
}

/// Builds the document without encoding it, so tests can inspect it.
Future<pw.Document> composeHealthPdf(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required String languageCode,
  required ByteData naskh,
  required ByteData sans,
  required DateTime now,
  HealthPdfExtras extras = const HealthPdfExtras(),
}) async {
  final locale = Locale(languageCode);
  final ar = locale.languageCode == 'ar';
  await initializeDateFormatting(ar ? 'ar' : 'en');
  final s = l10nFor(locale.languageCode);
  final naskhFont = pw.Font.ttf(naskh);
  final sansFont = pw.Font.ttf(sans);
  final dir = ar ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  final date = DateFormat.yMMMd(ar ? 'ar' : 'en');

  final base = pw.TextStyle(
    font: ar ? naskhFont : sansFont,
    fontFallback: [ar ? sansFont : naskhFont],
    fontSize: 11,
  );
  pw.TextStyle bold(double size) =>
      base.copyWith(fontSize: size, fontWeight: pw.FontWeight.bold);

  pw.Widget line(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Text(
      '$label: ${value.trim().isEmpty ? s.shareNone : value}',
      textDirection: dir,
    ),
  );

  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: pw.Text(text, style: bold(15), textDirection: dir),
  );

  // Two photos per row, each scaled to fit a fixed box so a row never
  // outgrows a page.
  List<pw.Widget> photoRows(List<PdfPhoto> photos) {
    pw.Widget cell(PdfPhoto ph) => pw.Expanded(
      child: pw.Container(
        height: 220,
        alignment: pw.Alignment.center,
        child: pw.Image(
          ph.width == null
              ? pw.MemoryImage(ph.bytes)
              : pw.RawImage(
                  bytes: ph.bytes,
                  width: ph.width!,
                  height: ph.height!,
                ),
          fit: pw.BoxFit.contain,
        ),
      ),
    );
    return [
      for (var i = 0; i < photos.length; i += 2)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            children: [
              cell(photos[i]),
              pw.SizedBox(width: 8),
              if (i + 1 < photos.length)
                cell(photos[i + 1])
              else
                pw.Expanded(child: pw.SizedBox()),
            ],
          ),
        ),
    ];
  }

  pw.Widget adherenceTable(List<PdfAdherenceRow> rows) {
    pw.Widget cell(String text, {bool head = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(text, style: head ? bold(11) : base, textDirection: dir),
    );
    // pw.Table lays columns out left to right; flip them for RTL.
    List<pw.Widget> ordered(List<pw.Widget> cells) =>
        ar ? cells.reversed.toList() : cells;
    const flex = [3.0, 2.0, 1.0];
    final widths = <int, pw.TableColumnWidth>{
      for (var i = 0; i < flex.length; i++)
        i: pw.FlexColumnWidth(ar ? flex[flex.length - 1 - i] : flex[i]),
    };
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      columnWidths: widths,
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: ordered([
            cell(s.shareMedicine, head: true),
            cell(s.shareTakenOfDue, head: true),
            cell(s.sharePercent, head: true),
          ]),
        ),
        for (final r in rows)
          pw.TableRow(
            children: ordered([
              cell(r.medicine),
              cell('${r.taken} / ${r.due}'),
              cell('${r.percent}%'),
            ]),
          ),
      ],
    );
  }

  final p = profile;
  final contact = p == null
      ? ''
      : [
          p.emergencyContactName,
          p.emergencyContactPhone,
        ].where((e) => e.trim().isNotEmpty).join(' · ');

  final doc = pw.Document(
    title: s.sharePdfTitle,
    creator: 'Muied',
    subject: s.shareEnteredByPatient,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      textDirection: dir,
      theme: pw.ThemeData.withFont(
        base: ar ? naskhFont : sansFont,
        fontFallback: [ar ? sansFont : naskhFont],
      ),
      footer: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Expanded(
              child: pw.Text(
                '${s.shareGenerated} · ${s.shareEnteredByPatient}',
                style: base.copyWith(fontSize: 9, color: PdfColors.grey700),
                textDirection: dir,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: muiedRepoUrl,
              width: 34,
              height: 34,
              drawText: false,
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.Text(s.sharePdfTitle, style: bold(22), textDirection: dir),
        pw.SizedBox(height: 4),
        pw.Text(
          s.shareCreatedOn(date.format(now)),
          style: base.copyWith(color: PdfColors.grey700),
          textDirection: dir,
        ),
        pw.Text(
          s.shareEnteredByPatient,
          style: base.copyWith(color: PdfColors.grey700),
          textDirection: dir,
        ),
        heading(s.sharePatient),
        line(s.shareName, p?.name ?? ''),
        line(
          s.shareBirthDate,
          p?.birthDate == null ? '' : date.format(p!.birthDate!),
        ),
        line(
          s.shareSex,
          p == null
              ? ''
              : switch (p.sex) {
                  Sex.male => s.sexMale,
                  Sex.female => s.sexFemale,
                  Sex.unspecified => '',
                },
        ),
        line(
          s.shareBloodType,
          p == null || p.bloodType.name == 'unknown' ? '' : p.bloodType.label,
        ),
        line(s.shareHeight, p?.heightCm?.toStringAsFixed(0) ?? ''),
        line(s.shareWeight, p?.weightKg?.toStringAsFixed(1) ?? ''),
        line(s.shareAllergies, p?.allergies ?? ''),
        line(s.shareConditions, p?.chronicConditions ?? ''),
        line(s.shareContact, contact),
        heading(s.shareMedicinesRow),
        if (activeMedicines.isEmpty)
          pw.Text(s.shareNone, textDirection: dir)
        else
          for (final m in activeMedicines)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text(
                [
                  m.name,
                  if (m.dose.isNotEmpty) m.dose,
                  if (m.form.isNotEmpty) m.form,
                  if (m.timesOfDay.isNotEmpty)
                    '${s.shareTimes}: ${m.timesOfDay.join(', ')}',
                ].join(' · '),
                textDirection: dir,
              ),
            ),
        if (extras.adherence != null) ...[
          heading(s.shareAdherenceTitle(pdfAdherenceDays)),
          if (extras.adherence!.isEmpty)
            pw.Text(s.shareNoDosesDue, textDirection: dir)
          else
            adherenceTable(extras.adherence!),
        ],
        heading(s.shareRecordsSection),
        if (records.isEmpty)
          pw.Text(s.shareNone, textDirection: dir)
        else
          for (final r in records) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(r.title, style: bold(12), textDirection: dir),
                  pw.Text(
                    '${s.recordType(r.type)} · ${date.format(r.date)}',
                    style: base.copyWith(color: PdfColors.grey700),
                    textDirection: dir,
                  ),
                  if (r.hospital.isNotEmpty)
                    pw.Text(
                      '${s.shareHospital}: ${r.hospital}',
                      textDirection: dir,
                    ),
                  if (r.doctor.isNotEmpty)
                    pw.Text(
                      '${s.shareDoctor}: ${r.doctor}',
                      textDirection: dir,
                    ),
                  if (r.notes.isNotEmpty)
                    pw.Text('${s.shareNotes}: ${r.notes}', textDirection: dir),
                  if (extras.files[r.id]?.isNotEmpty ?? false)
                    pw.Text(
                      '${s.shareAttachedFiles}: ${extras.files[r.id]!.join('، ')}',
                      textDirection: dir,
                    ),
                ],
              ),
            ),
            ...photoRows(extras.photos[r.id] ?? const []),
          ],
      ],
    ),
  );
  return doc;
}
