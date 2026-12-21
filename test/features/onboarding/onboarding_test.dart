import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/router.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/features/reminders/medicine_form_page.dart';
import 'package:mouid/ui/bottom_nav.dart';
import 'package:mouid/l10n/app_localizations.dart';
import 'package:mouid/features/home/home_page.dart';
import 'package:mouid/features/onboarding/onboarding_page.dart';

import '../../helpers/test_app.dart';

Future<void> _toLastStep(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('continueButton')));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.byKey(const Key('continueButton')));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _toProfileSetup(WidgetTester tester) async {
  await _toLastStep(tester);
  await tester.tap(find.byKey(const Key('ageCheckbox')));
  await tester.tap(find.byKey(const Key('termsCheckbox')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('continueButton')));
  await tester.pumpAndSettle();
}

/// Unmounts the app so drift's stream-cancel timers fire before the
/// pending-timer check.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('first launch shows onboarding', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    expect(find.text('Muied'), findsOneWidget);
    expect(find.text('Your health, in order'), findsOneWidget);
    expect(find.byType(MuiedBottomNav), findsNothing);
  });

  testWidgets('three steps, terms checkboxes gate the last one', (
    tester,
  ) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    await _toLastStep(tester);
    expect(find.text('One last thing'), findsOneWidget);
    bool enabled() => tester
        .widget<Semantics>(
          find
              .descendant(
                of: find.byKey(const Key('continueButton')),
                matching: find.byType(Semantics),
              )
              .first,
        )
        .properties
        .enabled!;
    expect(enabled(), isFalse);
    await tester.tap(find.byKey(const Key('ageCheckbox')));
    await tester.pump();
    expect(enabled(), isFalse);
    await tester.tap(find.byKey(const Key('termsCheckbox')));
    await tester.pump();
    expect(enabled(), isTrue);
  });

  testWidgets(
    'after onboarding lands on profile setup, first medicine, then home',
    (tester) async {
      await pumpMouid(tester, onboarded: false, locale: 'en');
      await _toProfileSetup(tester);
      expect(find.text('Set up your profile'), findsOneWidget);
      await tester.tap(find.byKey(const Key('skipButton')));
      await tester.pumpAndSettle();
      expect(find.byType(FirstMedicinePage), findsOneWidget);
      expect(find.text('Add your first medicine'), findsOneWidget);
      await tester.tap(find.byKey(const Key('laterButton')));
      await tester.pumpAndSettle();
      // The shell uses MuiedBottomNav, not Material's NavigationBar.
      expect(find.byType(MuiedBottomNav), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MuiedBottomNav)),
      );
      expect(container.read(settingsProvider).value!.onboarded, isTrue);
      await _unmount(tester);
    },
  );

  testWidgets('first medicine step opens the medicine form', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'en');
    await _toProfileSetup(tester);
    await tester.tap(find.byKey(const Key('skipButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addFirstMedicineButton')));
    await tester.pumpAndSettle();
    expect(find.byType(MedicineFormPage), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MedicineFormPage)),
    );
    expect(container.read(settingsProvider).value!.onboarded, isTrue);
    expect(
      container
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      '/reminders/medicine/new',
    );
    await _unmount(tester);
  });

  testWidgets('first medicine step renders in ar without overflow', (
    tester,
  ) async {
    await pumpMouid(tester, onboarded: false, locale: 'ar');
    await _toProfileSetup(tester);
    await tester.tap(find.byKey(const Key('skipButton')));
    await tester.pumpAndSettle();
    expect(find.text('أضف دواءك الأول'), findsOneWidget);
    expect(find.text('لاحقاً'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _unmount(tester);
  });

  testWidgets('renders in ar at 360x690 without overflow', (tester) async {
    await pumpMouid(tester, onboarded: false, locale: 'ar');
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _toLastStep(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const OnboardingPage(),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
