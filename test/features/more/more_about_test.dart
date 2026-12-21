import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformAssetBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/more/about_page.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('more shows the profile summary and navigates', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              name: const Value('Salma'),
              bloodType: const Value(BloodType.oPos),
              allergies: const Value('Penicillin, Dust'),
            ),
          ),
    );
    await pumpL10nPage(tester, const MorePage(), db: db);
    expect(find.text('Salma'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Share with a doctor'), findsOneWidget);
    await tester.tap(find.text('Share with a doctor'));
    await settle(tester);
    expect(find.text('at /more/share'), findsOneWidget);
  });

  testUi('more renders in ar and en without overflow', (tester) async {
    for (final lang in ['ar', 'en']) {
      final db = memoryDb();
      addTearDown(db.close);
      await pumpL10nPage(tester, const MorePage(), db: db, lang: lang);
      expect(tester.takeException(), isNull);
    }
  });

  testUi('about renders in ar without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const AboutPage(), db: db, lang: 'ar');
    expect(find.textContaining('OpenRouter'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('جامعة الملك سعود'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('جامعة الملك سعود'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('about shows the installed version and the not-affiliated line', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Muied',
      packageName: 'sa.muied',
      version: '2.3.4',
      buildNumber: '56',
      buildSignature: '',
    );
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const AboutPage(), db: db);
    expect(find.text('Version 2.3.4 (56)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Not affiliated with'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        'Not affiliated with or endorsed by the Ministry of Health '
        'or Sehhaty.',
      ),
      findsOneWidget,
    );
  });

  testUi('about shows the not-affiliated line in ar', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const AboutPage(), db: db, lang: 'ar');
    await tester.scrollUntilVisible(
      find.textContaining('غير تابع لوزارة الصحة'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('غير تابع لوزارة الصحة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('licences row opens the licence page with the OFL fonts', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const AboutPage(), db: db);
    await tester.scrollUntilVisible(
      find.byKey(const Key('aboutLicences')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('aboutLicences')));
    // The licence list keeps a spinner while it loads, so no pumpAndSettle.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('font licences carry the SIL OFL texts from assets', (
    tester,
  ) async {
    // A fresh bundle: rootBundle may hold futures cached in the fake-async
    // zone of an earlier test.
    final entries = (await tester.runAsync(
      () => fontLicenceEntries(PlatformAssetBundle()).toList(),
    ))!;
    expect(entries.map((e) => e.packages.single), fontLicences.keys);
    for (final e in entries) {
      final text = e.paragraphs.map((p) => p.text).join('\n');
      expect(
        text,
        contains('SIL Open Font License, Version 1.1'),
        reason: e.packages.single,
      );
      expect(text, contains('Copyright'), reason: e.packages.single);
    }
    expect(entries.first.paragraphs.first.text, contains('2017 IBM Corp.'));
  });
}
