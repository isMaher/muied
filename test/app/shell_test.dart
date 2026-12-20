import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mouid/features/more/about_page.dart';
import 'package:mouid/ui/bottom_nav.dart';

import '../helpers/test_app.dart';

void main() {
  testMouid('arabic locale sets TextDirection.rtl', (tester) async {
    await pumpMouid(tester, locale: 'ar');
    final dir = Directionality.of(tester.element(find.byType(MuiedBottomNav)));
    expect(dir, TextDirection.rtl);
  });

  testMouid('bottom bar has 5 tabs', (tester) async {
    await pumpMouid(tester);
    expect(find.byType(MuiedBottomNav), findsOneWidget);
    expect(find.byType(MuiedNavItem), findsNWidgets(5));
  });

  testMouid('every shell tab renders in ar at 360x690 without overflow',
      (tester) async {
    await pumpMouid(tester, locale: 'ar');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byType(MuiedNavItem).at(i));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'tab $i');
    }
  });

  testMouid('about page shows original team credit', (tester) async {
    await pumpMouid(tester, locale: 'en');
    await tester.tap(find.byType(MuiedNavItem).at(4));
    await tester.pumpAndSettle();
    // The About row sits below the fold at 360x690: bring it into view
    // first, or the tap misses, the page never opens and the expectations
    // below fail.
    await tester.ensureVisible(find.text('About'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    final aboutList = find.descendant(
        of: find.byType(AboutPage), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(
        find.textContaining('Not affiliated with'), 200,
        scrollable: aboutList.first);
    expect(find.textContaining('Khalid AlDawood'), findsOneWidget);
    expect(find.textContaining('Prof. Abdelmonim Artoli'), findsOneWidget);
    expect(find.textContaining('Not affiliated with'), findsOneWidget);
  });
}
