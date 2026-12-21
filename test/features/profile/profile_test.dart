import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/profile/profile_page.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

import 'package:mouid/features/profile/data/profile_repository.dart';

void main() {
  testUi('profile form saves blood type and allergies as chips', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const ProfilePage(), db: db);

    await tester.tap(find.byKey(const Key('bloodTypeField')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('O+').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(
      find.byKey(const Key('allergiesField')),
      'Penicillin',
    );
    await tester.tap(find.text('Add').first);
    await tester.pump();
    expect(find.text('Penicillin'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('conditionsField')), 'Asthma');
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveProfileButton')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pump();
    await settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProfilePage)),
    );
    final p = (await tester.runAsync(
      () => container.read(profileRepositoryProvider).watch().first,
    ))!;
    expect(p.bloodType, BloodType.oPos);
    expect(p.allergies, 'Penicillin');
    expect(p.chronicConditions, 'Asthma');
  });

  testUi('profile has Cancel and Save in the bottom bar', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const ProfilePage(), db: db);
    expect(find.byKey(const Key('cancelProfileButton')), findsOneWidget);
    expect(find.byKey(const Key('saveProfileButton')), findsOneWidget);
  });

  testUi('profile renders in ar at 360x690 without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              name: const Value('سلمى'),
              allergies: const Value('البنسلين، الغبار'),
              chronicConditions: const Value('الربو'),
            ),
          ),
    );
    await pumpL10nPage(tester, const ProfilePage(), db: db, lang: 'ar');
    expect(find.text('البنسلين'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('emergency phone field is LTR in ar (M-06)', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              emergencyContactPhone: const Value('+966 512 345 678'),
            ),
          ),
    );
    await pumpL10nPage(tester, const ProfilePage(), db: db, lang: 'ar');
    await tester.scrollUntilVisible(
      find.byKey(const Key('contactPhoneField')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final field = tester.widget<TextField>(
      find.byKey(const Key('contactPhoneField')),
    );
    expect(field.textDirection, TextDirection.ltr);
    expect(field.textAlign, TextAlign.right);
    expect(field.controller!.text, '+966 512 345 678');
    expect(tester.takeException(), isNull);
  });
}
