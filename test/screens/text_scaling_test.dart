import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/reminders/reminders_widgets.dart';

import 'screens_harness.dart';

/// M-50: at 200% text and 360x690 the main screens lay out with no
/// overflow, in English and Arabic.
void main() {
  for (final screen in Screen.values) {
    for (final lang in ['en', 'ar']) {
      testWidgets('${screen.name} at 200% text has no overflow ($lang)', (
        tester,
      ) async {
        // Describe each error while its element is still mounted.
        final errors = <String>[];
        final cut = <String>{};
        final previous = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.toString());
        try {
          await pumpScreen(tester, screen, lang: lang, textScale: 2);
          cut.addAll(cutTitles(tester));
          await scrollThrough(tester);
          cut.addAll(cutTitles(tester));
          if (screen == Screen.onboarding) {
            // Steps 2 and 3, including the age and terms checkboxes.
            for (var step = 0; step < 2; step++) {
              final next = find.byKey(const Key('continueButton'));
              await tester.ensureVisible(next);
              await tester.tap(next);
              await tester.pump(const Duration(milliseconds: 400));
              await scrollThrough(tester);
              cut.addAll(cutTitles(tester));
            }
          }
          await unmount(tester);
        } finally {
          FlutterError.onError = previous;
        }
        final messages = [
          for (final e in errors)
            e
                .split('\n')
                .where((l) {
                  return l.contains('overflowed') ||
                      l.contains('error-causing widget') ||
                      l.contains('file://');
                })
                .join('\n'),
        ];
        expect(messages, isEmpty, reason: messages.join('\n---\n'));
        expect(cut, isEmpty, reason: cut.join('\n'));
      }, skip: knownOverflow.containsKey(screen));
    }
  }
}

/// Headings (18px and up before scaling) and Reminders filter labels that
/// were cut with "…" or broke inside a word (the widest word is wider than
/// the text box).
Iterable<String> cutTitles(WidgetTester tester) sync* {
  final filters = find
      .descendant(
        of: find.byType(RemSegmentedFilter),
        matching: find.byType(RichText),
      )
      .evaluate()
      .map((e) => e.renderObject)
      .toSet();
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final size = p.text.style?.fontSize ?? 0;
    if (size < 18 && !filters.contains(p)) continue;
    final text = p.text.toPlainText();
    if (p.didExceedMaxLines) yield 'cut: $text';
    if (p.computeMinIntrinsicWidth(double.infinity) > p.size.width + 0.5) {
      yield 'broken word: $text';
    }
  }
}

/// Screens whose 200% overflows belong to work in progress elsewhere.
/// Each entry names the overflowing widget; remove it once fixed.
/// Skipped tests are left out of the overflow gate until then.
const knownOverflow = <Screen, String>{};
