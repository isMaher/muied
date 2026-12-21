import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/sos/emergency_numbers.dart';
import 'package:mouid/core/platform/uri_launcher.dart';
import 'package:mouid/features/sos/sos_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';

/// The phone is set to Saudi Arabia unless a test says otherwise.
final _sa = deviceCountryProvider.overrideWithValue('SA');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('sos lists 997 998 999 911 and launches tel uri', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final launched = <Uri>[];
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      overrides: [
        _sa,
        uriLauncherProvider.overrideWithValue((u) async {
          launched.add(u);
          return true;
        }),
      ],
    );
    for (final n in ['997', '998', '999', '911']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('Ambulance'), findsOneWidget);
    expect(find.text('Unified emergency'), findsOneWidget);
    await tester.tap(find.text('997'));
    await settle(tester);
    expect(launched.single.toString(), 'tel:997');
  });

  testUi('sos card shows profile data and renders in ar without overflow', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              name: const Value('سلمى'),
              bloodType: const Value(BloodType.oPos),
              allergies: const Value('البنسلين'),
              emergencyContactName: const Value('أحمد'),
              emergencyContactPhone: const Value('0500000000'),
            ),
          ),
    );
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      lang: 'ar',
      overrides: [_sa],
    );
    expect(find.text('الإسعاف'), findsOneWidget);
    expect(find.text('الدفاع المدني'), findsOneWidget);
    expect(find.text('الشرطة'), findsOneWidget);
    expect(find.text('الطوارئ الموحد'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('البنسلين'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('sos shows a contact call tile', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final launched = <Uri>[];
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              emergencyContactName: const Value('Ahmed'),
              emergencyContactPhone: const Value('0500000000'),
            ),
          ),
    );
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      overrides: [
        _sa,
        uriLauncherProvider.overrideWithValue((u) async {
          launched.add(u);
          return true;
        }),
      ],
    );
    await tester.tap(find.byKey(const Key('sos-contact')));
    await settle(tester);
    expect(launched.single.toString(), 'tel:0500000000');
  });

  testUi('phone numbers stay left to right in ar (M-06)', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              emergencyContactName: const Value('أحمد'),
              emergencyContactPhone: const Value('+966 512 345 678'),
            ),
          ),
    );
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      lang: 'ar',
      overrides: [_sa],
    );

    // Emergency numbers are laid out LTR.
    final n997 = tester.widget<Text>(find.text('997'));
    expect(n997.textDirection, TextDirection.ltr);

    // The contact phone is isolated LTR inside the Arabic line, so the
    // "+" stays in front of 966.
    final contact = tester.widget<Text>(
      find.byKey(const Key('sos-contact-text')),
    );
    expect(contact.data, 'أحمد · \u2066+966 512 345 678\u2069');
    expect(tester.takeException(), isNull);
  });

  testUi('known blood type renders LTR so A+ is not shown as +A', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(bloodType: const Value(BloodType.aPos)),
          ),
    );
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      lang: 'ar',
      overrides: [_sa],
    );
    final blood = tester.widget<Text>(find.byKey(const Key('sos-blood')));
    expect(blood.data, 'A+');
    expect(blood.textDirection, TextDirection.ltr);
  });

  for (final (lang, word) in [('en', 'Unknown'), ('ar', 'غير معروفة')]) {
    testUi('unknown blood type shows "$word", never "?" ($lang, M-08)', (
      tester,
    ) async {
      final db = memoryDb();
      addTearDown(db.close);
      await tester.runAsync(
        () => db
            .into(db.profiles)
            .insert(ProfilesCompanion.insert(name: const Value('Salma'))),
      );
      await pumpPage(
        tester,
        const SosPage(),
        db: db,
        lang: lang,
        overrides: [_sa],
      );
      expect(find.text(word), findsOneWidget);
      expect(find.text('?'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testUi('no profile yet still shows Unknown blood type', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(tester, const SosPage(), db: db, overrides: [_sa]);
    expect(find.text('Unknown'), findsOneWidget);
    expect(find.text('?'), findsNothing);
  });

  testUi('Syria shows 110 for the ambulance, laid out LTR', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final launched = <Uri>[];
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      lang: 'ar',
      overrides: [
        deviceCountryProvider.overrideWithValue('SY'),
        uriLauncherProvider.overrideWithValue((u) async {
          launched.add(u);
          return true;
        }),
      ],
    );
    for (final n in ['110', '113', '112']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('997'), findsNothing);
    expect(find.text('الإسعاف'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('110')).textDirection,
      TextDirection.ltr,
    );
    await tester.tap(find.text('110'));
    await settle(tester);
    expect(launched.single.toString(), 'tel:110');
    expect(tester.takeException(), isNull);
  });

  testUi('unknown country shows 112', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(
      tester,
      const SosPage(),
      db: db,
      overrides: [deviceCountryProvider.overrideWithValue('FR')],
    );
    expect(find.text('112'), findsOneWidget);
    expect(find.text('997'), findsNothing);
  });
}
