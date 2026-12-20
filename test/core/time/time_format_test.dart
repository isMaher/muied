import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/time/time_format.dart';

void main() {
  Future<String> render(
    WidgetTester tester, {
    required String lang,
    required bool use24h,
  }) async {
    late String out;
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data: MediaQueryData(alwaysUse24HourFormat: use24h),
          child: Builder(
            builder: (context) {
              out = formatTime(context, DateTime(2024, 6, 15, 20, 5));
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return out;
  }

  testWidgets('follows the device 12/24-hour setting', (tester) async {
    expect(await render(tester, lang: 'en', use24h: false), '8:05 PM');
    expect(await render(tester, lang: 'en', use24h: true), '20:05');
  });

  testWidgets('Arabic keeps Western digits like intl ar', (tester) async {
    expect(await render(tester, lang: 'ar', use24h: false), '8:05 م');
    expect(await render(tester, lang: 'ar', use24h: true), '20:05');
  });
}
