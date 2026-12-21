import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/theme.dart';
import 'package:mouid/l10n/l10n.dart';

/// One cell of the ar/en x light/dark matrix.
typedef UiCase = ({String lang, Brightness brightness});

const uiCases = <UiCase>[
  (lang: 'en', brightness: Brightness.light),
  (lang: 'en', brightness: Brightness.dark),
  (lang: 'ar', brightness: Brightness.light),
  (lang: 'ar', brightness: Brightness.dark),
];

String caseName(UiCase c) => '${c.lang}/${c.brightness.name}';

/// Pumps [child] with the Muied theme and l10n at 360x690.
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  String lang = 'en',
  Brightness brightness = Brightness.light,
  bool scaffold = true,
}) async {
  tester.view.physicalSize = const Size(360, 690);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: scaffold ? Scaffold(body: child) : child,
    ),
  );
  await tester.pump();
}

/// Runs [body] once per language and brightness.
void testMatrix(
  String name,
  Future<void> Function(WidgetTester tester, UiCase c) body,
) {
  for (final c in uiCases) {
    testWidgets('$name (${caseName(c)})', (tester) async {
      await body(tester, c);
      expect(tester.takeException(), isNull);
    });
  }
}
