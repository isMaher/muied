import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/help/help_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('help lists 8 questions in en and ar', (tester) async {
    for (final lang in ['en', 'ar']) {
      final db = memoryDb();
      addTearDown(db.close);
      await pumpL10nPage(tester, const HelpPage(), db: db, lang: lang);
      expect(find.byType(ExpansionTile), findsNWidgets(8));
      expect(tester.takeException(), isNull);
    }
  });

  testUi('first answer links to the reminder check', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const HelpPage(), db: db);
    await tester.tap(find.text("My reminders don't arrive"));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unrestricted'), findsOneWidget);
    await tester.tap(find.byKey(const Key('helpOpenCheck')));
    await settle(tester);
    expect(find.text('at /more/reminder-check'), findsOneWidget);
  });

  testUi('emergency answer names 997', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const HelpPage(), db: db, lang: 'ar');
    await tester.tap(find.text('بمن أتصل في الطوارئ؟'));
    await tester.pumpAndSettle();
    expect(find.textContaining('997'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
