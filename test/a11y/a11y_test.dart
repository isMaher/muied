import 'package:flutter/material.dart';

import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/lock/lock_gate.dart';
import 'package:mouid/core/lock/lock_service.dart';
import 'package:mouid/features/emergency_card/emergency_card_page.dart';
import 'package:mouid/features/feedback/feedback_page.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:mouid/features/onboarding/onboarding_page.dart';
import 'package:mouid/features/profile/profile_page.dart';
import 'package:mouid/features/records/record_detail_page.dart';
import 'package:mouid/features/records/record_form_page.dart';
import 'package:mouid/features/reminders/appointment_form_page.dart';
import 'package:mouid/features/reminders/medicine_form_page.dart';
import 'package:mouid/features/settings/settings_page.dart';
import 'package:mouid/features/sos/lock_emergency_panel.dart';

import '../screens/screens_harness.dart';

/// M-37 / M-45: every main screen, in English and Arabic, meets Flutter's
/// built-in accessibility guidelines: 48x48 (Android) and 44x44 (iOS) tap
/// targets, a label on every tappable node, and AA text contrast.
void main() {
  final pages = <String, Widget Function()>{
    'records detail': () => const RecordDetailPage(recordId: 1),
    'records form': () => const RecordFormPage(),
    'records edit form': () => const RecordFormPage(recordId: 1),
    'medicine form': () => const MedicineFormPage(),
    'medicine edit form': () => const MedicineFormPage(medicineId: 1),
    'appointment form': () => const AppointmentFormPage(),
    'appointment edit form': () => const AppointmentFormPage(appointmentId: 1),
    'emergency card': () => const EmergencyCardPage(),
    'more': () => const MorePage(),
    'settings': () => const SettingsPage(),
    'profile': () => const ProfilePage(),
    'feedback': () => const FeedbackPage(),
    'profile setup': () => const ProfileSetupPage(),
    'lock gate': () => LockGate(
      enabled: true,
      emergencyPanel: (back) => LockEmergencyPanel(onBack: back),
      child: const SizedBox(),
    ),
    'lock emergency panel': () => LockEmergencyPanel(onBack: () {}),
  };

  for (final lang in ['en', 'ar']) {
    for (final screen in Screen.values) {
      testWidgets('${screen.name} $lang', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpScreen(tester, screen, lang: lang);
        await _check(tester);
        handle.dispose();
        await unmount(tester);
      });
    }
    for (final MapEntry(key: name, value: build) in pages.entries) {
      testWidgets('$name $lang', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpPage(
          tester,
          build(),
          lang: lang,
          overrides: [lockServiceProvider.overrideWithValue(_NoLock())],
        );
        await _check(tester);
        handle.dispose();
        await unmount(tester);
      });
    }
  }

  group('screen reader', () {
    testWidgets('SOS tiles are named as calls', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, Screen.sos);
      expect(find.bySemanticsLabel('Call 997, Ambulance'), findsOneWidget);
      await pumpScreen(tester, Screen.sos, lang: 'ar');
      expect(
        find.bySemanticsLabel(RegExp(r'^اتصال بالرقم 997، ')),
        findsOneWidget,
      );
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('settings choices announce which one is selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [lockServiceProvider.overrideWithValue(_NoLock())],
      );
      // No language saved: "System" is the current choice.
      expect(
        tester.getSemantics(find.byKey(const Key('lang-system'))),
        isSemantics(
          label: 'System language',
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('lang-en'))),
        isSemantics(
          label: 'English',
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('switch rows read title and state as one node', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [lockServiceProvider.overrideWithValue(_NoLock())],
      );
      final node = tester
          .getSemantics(find.byKey(const Key('hijriSwitch')))
          .getSemanticsData();
      expect(node.label, contains('Hijri'));
      expect(node.flagsCollection.isToggled, isNot(Tristate.none));
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('allergy chips say they remove the item', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(tester, const ProfilePage());
      expect(find.bySemanticsLabel('Remove Penicillin'), findsOneWidget);
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('medicine time pills have a named remove button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPage(tester, const MedicineFormPage(medicineId: 1));
      expect(find.byTooltip('Remove 08:00'), findsOneWidget);
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('page titles are headers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(tester, const MorePage());
      expect(
        tester.getSemantics(find.text('More').first),
        isSemantics(label: 'More', isHeader: true),
      );
      handle.dispose();
      await unmount(tester);
    });
  });
}

/// Runs the guidelines on the first screenful, then again after scrolling
/// every list to its end. Collects every failure before failing, so one run
/// lists all problems on the screen.
Future<void> _check(WidgetTester tester) async {
  final failures = <String>[];
  Future<void> guidelines(String where) async {
    for (final g in [
      androidTapTargetGuideline,
      iOSTapTargetGuideline,
      labeledTapTargetGuideline,
      textContrastGuideline,
    ]) {
      final result = await g.evaluate(tester);
      if (!result.passed) {
        failures.add('[$where] ${g.description}\n${result.reason}');
      }
    }
  }

  await guidelines('top');
  await scrollThrough(tester);
  await tester.pump(const Duration(milliseconds: 300));
  await guidelines('end');
  expect(failures, isEmpty, reason: failures.join('\n'));
}

class _NoLock implements LockService {
  @override
  Future<bool> authenticate(String reason) async => false;
  @override
  Future<bool> isAvailable() async => true;
}
