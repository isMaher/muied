import 'dart:isolate';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/share/pdf_builder.dart';
import 'package:mouid/features/share/share_page.dart';
import 'package:mouid/l10n/l10n.dart';

import '../../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final lang in ['en', 'ar']) {
    test('pdf builder returns non-empty bytes for $lang', () async {
      final bytes = await buildHealthPdf(
        Profile(
          id: 1,
          name: lang == 'ar' ? 'سلمى' : 'Salma',
          sex: Sex.female,
          bloodType: BloodType.oPos,
          allergies: 'x',
          chronicConditions: '',
          emergencyContactName: '',
          emergencyContactPhone: '',
        ),
        [
          Record(
            id: 1,
            type: RecordType.lab,
            title: lang == 'ar' ? 'تحليل دم' : 'Blood test',
            date: DateTime(2024, 6, 1),
            hospital: '',
            doctor: '',
            notes: '',
            createdAt: DateTime(2024),
            updatedAt: DateTime(2024),
          ),
        ],
        const [],
        locale: Locale(lang),
      );
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  }

  test('pdf notes the creation date and that the patient entered the data', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(en.shareCreatedOn('Dec 20, 2026'), 'Created on Dec 20, 2026');
    expect(en.shareEnteredByPatient, startsWith('Entered by the patient'));
    expect(ar.shareCreatedOn('٢٠ ديسمبر'), contains('٢٠ ديسمبر'));
    expect(ar.shareEnteredByPatient, contains('المريض'));
  });

  test('pdf layout runs in a separate isolate', () async {
    final naskh = await rootBundle.load(
      'assets/fonts/NotoNaskhArabic-Regular.ttf',
    );
    final sans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final bytes = await Isolate.run(
      () => layoutHealthPdf(
        null,
        const [],
        const [],
        languageCode: 'ar',
        naskh: naskh,
        sans: sans,
        now: DateTime(2026, 12, 20),
      ),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('pdf builder works with no profile and no data', () async {
    final bytes = await buildHealthPdf(
      null,
      const [],
      const [],
      locale: const Locale('en'),
    );
    expect(bytes, isNotEmpty);
  });

  testUi('share page excludes unchecked records', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      for (final t in ['Alpha', 'Beta', 'Gamma']) {
        await db
            .into(db.records)
            .insert(
              RecordsCompanion.insert(
                type: RecordType.visit,
                title: t,
                date: DateTime(2024, 6, 1),
              ),
            );
      }
    });
    List<Record>? built;
    String? sharedName;
    final cleaned = <String>[];
    await pumpPage(
      tester,
      const SharePage(),
      db: db,
      overrides: [
        sharedPdfCleanerProvider.overrideWithValue(
          (name) async => cleaned.add(name),
        ),
        healthPdfBuilderProvider.overrideWithValue((
          profile,
          records,
          meds, {
          required locale,
          extras = const HealthPdfExtras(),
        }) async {
          built = records;
          return Uint8List.fromList([1, 2, 3]);
        }),
        pdfSharerProvider.overrideWithValue((bytes, name) async {
          sharedName = name;
        }),
      ],
    );
    await tester.scrollUntilVisible(find.text('Beta'), 100);
    expect(find.text('Beta'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
    await tester.pump();
    await tester.tap(find.text('Beta'));
    await tester.pump();
    await tester.tap(find.text('Create PDF'));
    await settle(tester);
    expect(built!.map((r) => r.title), unorderedEquals(['Alpha', 'Gamma']));
    expect(sharedName, endsWith('.pdf'));
    // A stale copy from an earlier share is cleared before sharing again.
    expect(cleaned, [sharedName]);
    await tester.pumpWidget(const SizedBox());
    // And the fresh copy is cleared once the page closes.
    expect(cleaned, [sharedName, sharedName]);
  });

  testUi('photo and adherence options are off by default and reach the PDF', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    final asked = <(bool, bool)>[];
    final got = <HealthPdfExtras>[];
    const table = [PdfAdherenceRow('Aspirin', 3, 4)];
    await pumpPage(
      tester,
      const SharePage(),
      db: db,
      overrides: [
        sharedPdfCleanerProvider.overrideWithValue((name) async {}),
        shareExtrasLoaderProvider.overrideWithValue((
          records, {
          required photos,
          required adherence,
        }) async {
          asked.add((photos, adherence));
          return HealthPdfExtras(adherence: adherence ? table : null);
        }),
        healthPdfBuilderProvider.overrideWithValue((
          profile,
          records,
          meds, {
          required locale,
          extras = const HealthPdfExtras(),
        }) async {
          got.add(extras);
          return Uint8List.fromList([1]);
        }),
        pdfSharerProvider.overrideWithValue((bytes, name) async {}),
      ],
    );
    await tester.tap(find.text('Create PDF'));
    await settle(tester);
    expect(asked.last, (false, false));
    expect(got.last.adherence, isNull);

    await tester.ensureVisible(find.text('Include photos'));
    await tester.pump();
    await tester.tap(find.text('Include photos'));
    await tester.pump();
    await tester.ensureVisible(
      find.text('Include medicine adherence (last 30 days)'),
    );
    await tester.pump();
    await tester.tap(find.text('Include medicine adherence (last 30 days)'));
    await tester.pump();
    await tester.tap(find.text('Create PDF'));
    await settle(tester);
    expect(asked.last, (true, true));
    expect(got.last.adherence, table);
    expect(tester.takeException(), isNull);
  });

  testUi('share page renders in ar without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const SharePage(), db: db, lang: 'ar');
    expect(find.text('مشاركة مع الطبيب'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('share page with records renders in ar without overflow', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() async {
      for (final t in ['تحليل دم شامل للمريض', 'زيارة العيادة']) {
        await db
            .into(db.records)
            .insert(
              RecordsCompanion.insert(
                type: RecordType.lab,
                title: t,
                date: DateTime(2024, 6, 1),
              ),
            );
      }
    });
    await pumpPage(tester, const SharePage(), db: db, lang: 'ar');
    await tester.scrollUntilVisible(find.text('زيارة العيادة'), 100);
    expect(find.text('زيارة العيادة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
