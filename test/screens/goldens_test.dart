@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_harness.dart';

/// M-51: the six main screens in Arabic and English, light and dark, with
/// fixed fake data and a fixed clock. Regenerate with
/// `flutter test --tags golden --update-goldens` (see test/screens/README.md).
void main() {
  for (final screen in mainScreens) {
    for (final lang in ['en', 'ar']) {
      for (final brightness in Brightness.values) {
        final name = '${screen.name}_${lang}_${brightness.name}';
        testWidgets(name, (tester) async {
          await pumpScreen(tester, screen, lang: lang, brightness: brightness);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
          await unmount(tester);
        });
      }
    }
  }
}
