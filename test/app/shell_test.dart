import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('arabic locale sets TextDirection.rtl', (tester) async {
    await pumpMouid(tester, locale: 'ar');
    final dir = Directionality.of(tester.element(find.byType(NavigationBar)));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('bottom bar has 5 tabs', (tester) async {
    await pumpMouid(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  testWidgets('every shell tab renders in ar at 360x690 without overflow',
      (tester) async {
    await pumpMouid(tester, locale: 'ar');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byType(NavigationDestination).at(i));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'tab $i');
    }
  });

  testWidgets('about page shows original team credit', (tester) async {
    await pumpMouid(tester, locale: 'en');
    await tester.tap(find.byType(NavigationDestination).at(4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Khalid AlDawood'), findsOneWidget);
    expect(find.textContaining('Prof. Abdelmonim Artoli'), findsOneWidget);
  });
}
