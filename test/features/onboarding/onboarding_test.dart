import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/ui/bottom_nav.dart';
import 'package:mouid/app/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/test_app.dart';

void main() {
  testMouid('first launch shows onboarding', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    expect(find.text('Muied'), findsOneWidget);
    expect(find.byType(MuiedBottomNav), findsNothing);
  });

  testMouid('continue disabled until 18+ and terms checked', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    FilledButton button() =>
        tester.widget(find.byKey(const Key('continueButton')));
    expect(button().onPressed, isNull);
    await tester.tap(find.byKey(const Key('ageCheckbox')));
    await tester.pump();
    expect(button().onPressed, isNull);
    await tester.tap(find.byKey(const Key('termsCheckbox')));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testMouid('after onboarding lands on profile setup then home',
      (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    await tester.tap(find.byKey(const Key('ageCheckbox')));
    await tester.tap(find.byKey(const Key('termsCheckbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('continueButton')));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);
    await tester.tap(find.byKey(const Key('skipButton')));
    await tester.pumpAndSettle();
    expect(find.byType(MuiedBottomNav), findsOneWidget);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(MuiedBottomNav)));
    expect(container.read(settingsProvider).value!.onboarded, isTrue);
  });
}
