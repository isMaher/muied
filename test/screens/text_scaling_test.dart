import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_harness.dart';

/// M-50: at 200% text and 360x690 the main screens lay out with no
/// overflow, in English and Arabic.
void main() {
  for (final screen in Screen.values) {
    for (final lang in ['en', 'ar']) {
      testWidgets('${screen.name} at 200% text has no overflow ($lang)',
          (tester) async {
        // Describe each error while its element is still mounted.
        final errors = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.toString());
        try {
          await pumpScreen(tester, screen, lang: lang, textScale: 2);
          await scrollThrough(tester);
          if (screen == Screen.onboarding) {
            // Steps 2 and 3, including the age and terms checkboxes.
            for (var step = 0; step < 2; step++) {
              final next = find.byKey(const Key('continueButton'));
              await tester.ensureVisible(next);
              await tester.tap(next);
              await tester.pump(const Duration(milliseconds: 400));
              await scrollThrough(tester);
            }
          }
          await unmount(tester);
        } finally {
          FlutterError.onError = previous;
        }
        final messages = [
          for (final e in errors)
            e.split('\n').where((l) {
              return l.contains('overflowed') ||
                  l.contains('error-causing widget') ||
                  l.contains('file://');
            }).join('\n'),
        ];
        expect(messages, isEmpty, reason: messages.join('\n---\n'));
      }, skip: knownOverflow.containsKey(screen));
    }
  }
}

/// Screens whose 200% overflows belong to work in progress elsewhere.
/// Each entry names the overflowing widget; remove it once fixed.
/// Skipped tests are left out of the overflow gate until then.
const knownOverflow = <Screen, String>{};
