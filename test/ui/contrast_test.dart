import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/more/more_kit.dart';
import 'package:mouid/ui/tokens.dart';

import 'ui_harness.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (mode, c) in [
    ('light', MuiedColors.light),
    ('dark', MuiedColors.dark),
  ]) {
    group('$mode tokens meet WCAG AA', () {
      // Normal text: 4.5:1.
      final text = <String, (Color, Color)>{
        'ink / background': (c.ink, c.background),
        'ink / surface': (c.ink, c.surface),
        'inkMuted / surface': (c.inkMuted, c.surface),
        'inkMuted / surfaceMuted': (c.inkMuted, c.surfaceMuted),
        'onPrimary / primary': (c.onPrimary, c.primary),
        'onDanger / danger': (c.onDanger, c.danger),
        'danger / dangerSoft': (c.danger, c.dangerSoft),
        'danger / surface': (c.danger, c.surface),
        'danger / background': (c.danger, c.background),
        'onBand / band': (c.onBand, c.band),
        'onAccentSoft / accentSoft': (c.onAccentSoft, c.accentSoft),
        'primary / surface': (c.primary, c.surface),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in text.entries) {
        test('$name >= 4.5', () {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name is ${contrast(fg, bg).toStringAsFixed(2)}',
          );
        });
      }
      // Large text and glyphs: 3:1.
      final large = <String, (Color, Color)>{
        'danger / background (icons)': (c.danger, c.background),
        'primary / background (icons)': (c.primary, c.background),
        'onBand / band (large title)': (c.onBand, c.band),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in large.entries) {
        test('$name >= 3', () {
          expect(contrast(fg, bg), greaterThanOrEqualTo(3));
        });
      }
    });
  }

  test('danger is the AA red #B3261E in light mode', () {
    expect(MuiedColors.light.danger, const Color(0xFFB3261E));
    expect(
      contrast(const Color(0xFFFFFFFF), MuiedColors.light.danger),
      closeTo(6.54, 0.01),
    );
  });

  testMatrix('KitPage header uses band tokens', (tester, uc) async {
    await pumpUi(
      tester,
      const KitPage(title: 'Title', child: SizedBox()),
      lang: uc.lang,
      brightness: uc.brightness,
      scaffold: false,
    );
    final c = uc.brightness == Brightness.dark
        ? MuiedColors.dark
        : MuiedColors.light;
    final title = tester.widget<Text>(find.text('Title'));
    expect(title.style!.color, c.onBand);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      contrast(title.style!.color!, scaffold.backgroundColor!),
      greaterThanOrEqualTo(4.5),
    );
  });

  testMatrix('KitPrimaryButton text passes on primary', (tester, uc) async {
    await pumpUi(
      tester,
      KitPrimaryButton(label: 'Create PDF', onPressed: () {}),
      lang: uc.lang,
      brightness: uc.brightness,
    );
    final c = uc.brightness == Brightness.dark
        ? MuiedColors.dark
        : MuiedColors.light;
    final style = tester.widget<FilledButton>(find.byType(FilledButton)).style!;
    final fg = style.foregroundColor!.resolve({})!;
    final bg = style.backgroundColor!.resolve({})!;
    expect(fg, c.onPrimary);
    expect(contrast(fg, bg), greaterThanOrEqualTo(4.5));
  });

  testMatrix('KitChevron points to the trailing edge once', (tester, uc) async {
    await pumpUi(
      tester,
      const KitChevron(),
      lang: uc.lang,
      brightness: uc.brightness,
    );
    final icon = tester.widget<Icon>(find.byType(Icon));
    // chevron_right mirrors itself in RTL; swapping it by hand flips it back.
    expect(icon.icon, Icons.chevron_right);
    expect(icon.icon!.matchTextDirection, isTrue);
  });
}
