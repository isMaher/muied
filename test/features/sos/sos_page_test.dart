import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/sos/sos_page.dart';

import '../../support/harness.dart';

void main() {
  testUi('sos lists 997 998 999 911 and launches tel uri', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final launched = <Uri>[];
    await pumpPage(tester, const SosPage(), db: db, overrides: [
      uriLauncherProvider.overrideWithValue((u) async {
        launched.add(u);
        return true;
      }),
    ]);
    for (final n in ['997', '998', '999', '911']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('Ambulance'), findsOneWidget);
    expect(find.text('Unified emergency'), findsOneWidget);
    await tester.tap(find.text('997'));
    await settle(tester);
    expect(launched.single.toString(), 'tel:997');
  });

  testUi('sos card shows profile data and renders in ar without overflow',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(() => db.into(db.profiles).insert(
        ProfilesCompanion.insert(
            name: const Value('سلمى'),
            bloodType: const Value(BloodType.oPos),
            allergies: const Value('البنسلين'),
            emergencyContactName: const Value('أحمد'),
            emergencyContactPhone: const Value('0500000000'))));
    await pumpPage(tester, const SosPage(), db: db, lang: 'ar');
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
    await tester.runAsync(() => db.into(db.profiles).insert(
        ProfilesCompanion.insert(
            emergencyContactName: const Value('Ahmed'),
            emergencyContactPhone: const Value('0500000000'))));
    await pumpPage(tester, const SosPage(), db: db, overrides: [
      uriLauncherProvider.overrideWithValue((u) async {
        launched.add(u);
        return true;
      }),
    ]);
    await tester.tap(find.byKey(const Key('sos-contact')));
    await settle(tester);
    expect(launched.single.toString(), 'tel:0500000000');
  });
}
