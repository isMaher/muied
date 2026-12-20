import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('first launch shows onboarding', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    expect(find.text('Muied'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('continue disabled until 18+ and terms checked', (tester) async {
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

  testWidgets('after onboarding lands on profile setup then home',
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
    expect(find.byType(NavigationBar), findsOneWidget);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(NavigationBar)));
    expect(container.read(settingsProvider).value!.onboarded, isTrue);
  });
}
