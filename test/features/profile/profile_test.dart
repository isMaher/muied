import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/ui/bottom_nav.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mouid/core/db/providers.dart';

import 'package:mouid/features/profile/profile_page.dart';

import '../../helpers/test_app.dart';

void main() {
  testMouid('profile form saves blood type and allergies', (tester) async {
    await pumpMouid(tester, locale: 'en');
    await tester.tap(find.byType(MuiedNavItem).at(4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bloodTypeField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O+').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('allergiesField')), 'Penicillin');
    await tester.scrollUntilVisible(
        find.byKey(const Key('saveProfileButton')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final container = ProviderScope.containerOf(
        tester.element(find.byType(ProfilePage)));
    final p = (await tester.runAsync(
        () => container.read(profileRepositoryProvider).watch().first))!;
    expect(p.bloodType, BloodType.oPos);
    expect(p.allergies, 'Penicillin');
  });
}
