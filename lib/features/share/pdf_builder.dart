import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/db/database.dart';
import 'share_strings.dart';

/// Builds the one-file health summary a patient can hand to a doctor.
///
/// Fonts load on the calling isolate (rootBundle needs it); layout and
/// encoding run in a short-lived isolate so the UI keeps drawing frames.
Future<Uint8List> buildHealthPdf(
  Profile? profile,
  List<Record> records,
  List<Medicine> activeMedicines, {
  required Locale locale,
  DateTime? now,
}) async {
  final naskh = await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf');
  final sans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
  final lang = locale.languageCode;
  final created = now ?? DateTime.now();
  return Isolate.run(() => layoutHealthPdf(profile, records, activeMedicines,
      languageCode: lang, naskh: naskh, sans: sans, now: created));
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
}) async {
  final locale = Locale(languageCode);
  final ar = locale.languageCode == 'ar';
  await initializeDateFormatting(ar ? 'ar' : 'en');
  final s = ShareStrings.forLanguage(locale.languageCode);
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
        child: pw.Text('$label: ${value.trim().isEmpty ? s.none : value}',
            textDirection: dir),
      );

  pw.Widget heading(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(text, style: bold(15), textDirection: dir),
      );

  final p = profile;
  final contact = p == null
      ? ''
      : [p.emergencyContactName, p.emergencyContactPhone]
          .where((e) => e.trim().isNotEmpty)
          .join(' · ');

  final doc = pw.Document(
      title: s.pdfTitle, creator: 'Muied', subject: s.enteredByPatient);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      textDirection: dir,
      theme: pw.ThemeData.withFont(
        base: ar ? naskhFont : sansFont,
        fontFallback: [ar ? sansFont : naskhFont],
      ),
      footer: (_) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text('${s.generated} · ${s.enteredByPatient}',
            style: base.copyWith(fontSize: 9, color: PdfColors.grey700),
            textDirection: dir),
      ),
      build: (context) => [
        pw.Text(s.pdfTitle, style: bold(22), textDirection: dir),
        pw.SizedBox(height: 4),
        pw.Text(s.createdOn(date.format(now)),
            style: base.copyWith(color: PdfColors.grey700),
            textDirection: dir),
        pw.Text(s.enteredByPatient,
            style: base.copyWith(color: PdfColors.grey700),
            textDirection: dir),
        heading(s.patient),
        line(s.name, p?.name ?? ''),
        line(s.birthDate, p?.birthDate == null ? '' : date.format(p!.birthDate!)),
        line(s.sex, p == null ? '' : s.sexLabel(p.sex)),
        line(
            s.bloodType,
            p == null || p.bloodType.name == 'unknown'
                ? ''
                : p.bloodType.label),
        line(s.height, p?.heightCm?.toStringAsFixed(0) ?? ''),
        line(s.weight, p?.weightKg?.toStringAsFixed(1) ?? ''),
        line(s.allergies, p?.allergies ?? ''),
        line(s.conditions, p?.chronicConditions ?? ''),
        line(s.contact, contact),
        heading(s.medicines),
        if (activeMedicines.isEmpty)
          pw.Text(s.none, textDirection: dir)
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
                    '${s.times}: ${m.timesOfDay.join(', ')}',
                ].join(' · '),
                textDirection: dir,
              ),
            ),
        heading(s.records),
        if (records.isEmpty)
          pw.Text(s.none, textDirection: dir)
        else
          for (final r in records)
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
                  pw.Text('${s.recordType(r.type)} · ${date.format(r.date)}',
                      style: base.copyWith(color: PdfColors.grey700),
                      textDirection: dir),
                  if (r.hospital.isNotEmpty)
                    pw.Text('${s.hospital}: ${r.hospital}', textDirection: dir),
                  if (r.doctor.isNotEmpty)
                    pw.Text('${s.doctor}: ${r.doctor}', textDirection: dir),
                  if (r.notes.isNotEmpty)
                    pw.Text('${s.notes}: ${r.notes}', textDirection: dir),
                ],
              ),
            ),
      ],
    ),
  );
  return doc.save();
}
