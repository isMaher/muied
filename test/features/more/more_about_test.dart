import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/more/about_page.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('more shows the profile summary and navigates', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() => db.into(db.profiles).insert(
        ProfilesCompanion.insert(
            name: const Value('Salma'),
            bloodType: const Value(BloodType.oPos),
            allergies: const Value('Penicillin, Dust'))));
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
        find.textContaining('جامعة الملك سعود'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('جامعة الملك سعود'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
