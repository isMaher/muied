import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/emergency_card/emergency_card_page.dart';
import 'package:mouid/features/emergency_card/emergency_card_view.dart';
import 'package:mouid/features/emergency_card/phone_medical_info_page.dart';
import 'package:mouid/features/sos/emergency_numbers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';

final _longAllergies = List.generate(
  40,
  (i) => 'Penicillin derivative number $i with a long name',
);

Future<void> _pumpCard(
  WidgetTester tester,
  EmergencyCardData data, {
  required bool ar,
}) async {
  tester.view.physicalSize = cardLogicalSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(size: cardLogicalSize),
      child: EmergencyCardView(data: data, ar: ar),
    ),
  );
}

void main() {
  for (final ar in [false, true]) {
    testWidgets('card fits with long lists (${ar ? 'ar' : 'en'})', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        EmergencyCardData(
          name: ar ? 'سلمى عبد الرحمن الحربي' : 'Salma Abdulrahman Alharbi',
          bloodType: 'AB-',
          allergies: _longAllergies,
          conditions: List.filled(
            20,
            ar ? 'السكري من النوع الثاني' : 'Type 2 diabetes',
          ),
          medicines: List.filled(20, 'Metformin 500 mg'),
          contactName: 'Ahmed',
          contactPhone: '0500000000',
          callNumber: '997',
        ),
        ar: ar,
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text(ar ? 'في الطوارئ اتصل بـ 997' : 'In an emergency call 997'),
        findsOneWidget,
      );
      expect(find.text('AB-'), findsOneWidget);
      final dir = Directionality.of(tester.element(find.text('AB-')));
      expect(dir, ar ? TextDirection.rtl : TextDirection.ltr);
    });
  }

  testUi('page shares a 1080x2340 PNG with the lock screen hint', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = memoryDb();
    addTearDown(db.close);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              name: const Value('Salma'),
              bloodType: const Value(BloodType.oPos),
              allergies: Value(_longAllergies.join(', ')),
            ),
          ),
    );
    final shared = <(Uint8List, String)>[];
    await pumpPage(
      tester,
      const EmergencyCardPage(),
      db: db,
      overrides: [
        deviceCountryProvider.overrideWithValue('SY'),
        cardImageSharerProvider.overrideWithValue((png, text) async {
          shared.add((png, text));
        }),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('In an emergency call 110'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('shareCard')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('shareCard')));
    for (var i = 0; i < 10 && shared.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(shared, hasLength(1));
    final (png, text) = shared.single;
    expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final bd = ByteData.sublistView(png);
    expect(bd.getUint32(16), 1080);
    expect(bd.getUint32(20), 2340);
    expect(text, contains('lock screen'));
  });

  testUi('page in Arabic with the Arabic card has no overflow', (tester) async {
    SharedPreferences.setMockInitialValues({'emergencyCountry': 'SA'});
    final db = memoryDb();
    addTearDown(db.close);
    await pumpPage(
      tester,
      const EmergencyCardPage(),
      db: db,
      lang: 'ar',
      overrides: [deviceCountryProvider.overrideWithValue(null)],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('في الطوارئ اتصل بـ 997'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('English'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('In an emergency call 997'), findsOneWidget);
  });

  for (final lang in ['en', 'ar']) {
    testUi('phone steps page renders ($lang)', (tester) async {
      final db = memoryDb();
      addTearDown(db.close);
      await pumpPage(tester, const PhoneMedicalInfoPage(), db: db, lang: lang);
      expect(tester.takeException(), isNull);
      expect(find.text('Android'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('iPhone'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('iPhone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
