import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mouid/features/doctor_ai/ai_client.dart';
import 'package:mouid/features/doctor_ai/ai_config.dart';
import 'package:mouid/features/doctor_ai/ai_consent.dart';
import 'package:mouid/features/doctor_ai/ai_settings_section.dart';
import 'package:mouid/features/doctor_ai/doctor_ai_page.dart';
import 'package:mouid/features/sos/sos_page.dart' show uriLauncherProvider;
import 'package:mouid/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _openRouter = 'https://openrouter.ai/api';

class _Cfg extends AiConfigNotifier {
  _Cfg(this.e);
  final String e;
  @override
  AiConfig build() => AiConfig(endpoint: e, apiKey: 'sk-1');
}

http.Client _client(List<http.Request> log) => MockClient((r) async {
  log.add(r);
  return http.Response(
    jsonEncode({
      'choices': [
        {
          'message': {'content': 'Drink water'},
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
});

Widget _app(
  Widget home, {
  List<http.Request>? log,
  List<Uri>? opened,
  String endpoint = _openRouter,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [
    httpClientProvider.overrideWithValue(_client(log ?? [])),
    aiConfigProvider.overrideWith(() => _Cfg(endpoint)),
    uriLauncherProvider.overrideWithValue((u) async {
      opened?.add(u);
      return true;
    }),
  ],
  child: MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  ),
);

Future<void> _type(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await t.pump();
  await t.tap(find.byIcon(Icons.send_rounded));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('hosted endpoints need consent, own network does not', () {
    for (final e in [
      _openRouter,
      'https://api.example.com',
      'http://8.8.8.8',
    ]) {
      expect(needsAiConsent(e), isTrue, reason: e);
    }
    for (final e in [
      'http://localhost:11434',
      'http://127.0.0.1:11434',
      'http://10.0.2.2:11434',
      'http://192.168.1.20:11434',
      'http://172.20.0.5:11434',
      'http://mybox:11434',
      'http://ollama.local:11434',
    ]) {
      expect(needsAiConsent(e), isFalse, reason: e);
    }
    expect(aiServiceName(_openRouter), 'OpenRouter');
    expect(aiServiceName('https://api.example.com/v1'), 'api.example.com');
  });

  testWidgets('first message asks; Not now sends nothing, I agree sends', (
    t,
  ) async {
    final log = <http.Request>[];
    await t.pumpWidget(_app(const DoctorAiPage(), log: log));
    await t.pump();
    await _type(t, 'headache tips');
    expect(find.text('Before you ask Doctor.AI'), findsOneWidget);
    expect(
      find.text(
        'The questions you type go to OpenRouter (servers in the US) and to '
        'the AI model provider it picks.',
      ),
      findsOneWidget,
    );
    expect(find.text('Your records are never sent.'), findsOneWidget);
    expect(
      find.text("Don't type names, ID numbers or phone numbers."),
      findsOneWidget,
    );
    expect(
      find.text('Doctor.AI is not a doctor. In an emergency, call 997.'),
      findsOneWidget,
    );

    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(log, isEmpty);
    expect(find.text('headache tips'), findsOneWidget); // still in composer
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(aiConsentKey), isNull);

    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('I agree'));
    await t.pumpAndSettle();
    expect(log.length, 1);
    expect(find.text('Drink water'), findsOneWidget);
    expect(DateTime.tryParse(prefs.getString(aiConsentKey)!), isNotNull);

    await _type(t, 'more tips');
    expect(find.text('Before you ask Doctor.AI'), findsNothing);
    expect(log.length, 2);
  });

  testWidgets('stored consent skips the sheet', (t) async {
    SharedPreferences.setMockInitialValues({
      aiConsentKey: '2026-12-01T10:00:00.000',
    });
    final log = <http.Request>[];
    await t.pumpWidget(_app(const DoctorAiPage(), log: log));
    await t.pump();
    await _type(t, 'hi');
    expect(find.text('Before you ask Doctor.AI'), findsNothing);
    expect(log.length, 1);
  });

  testWidgets('own Ollama on the LAN never asks', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(
      _app(
        const DoctorAiPage(),
        log: log,
        endpoint: 'http://192.168.1.20:11434',
      ),
    );
    await t.pump();
    await _type(t, 'hi');
    expect(find.text('Before you ask Doctor.AI'), findsNothing);
    expect(log.length, 1);
  });

  testWidgets('privacy link opens the policy', (t) async {
    final opened = <Uri>[];
    await t.pumpWidget(_app(const DoctorAiPage(), opened: opened));
    await t.pump();
    await _type(t, 'hi');
    await t.tap(find.text('Privacy policy'));
    await t.pump();
    expect(opened, [Uri.parse(privacyPolicyUrl)]);
  });

  testWidgets('Arabic sheet and header', (t) async {
    t.view.physicalSize = const Size(360, 690);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const DoctorAiPage(), locale: const Locale('ar')));
    await t.pump();
    expect(find.text('المساعد'), findsOneWidget);
    expect(find.text('Doctor.AI'), findsOneWidget);
    await _type(t, 'سؤال');
    expect(t.takeException(), isNull);
    expect(find.text('قبل أن تسأل Doctor.AI'), findsOneWidget);
    expect(find.text('لا تُرسل سجلاتك أبداً.'), findsOneWidget);
    expect(find.text('أوافق'), findsOneWidget);
    expect(find.text('ليس الآن'), findsOneWidget);
  });

  testWidgets('settings switch withdraws consent', (t) async {
    SharedPreferences.setMockInitialValues({
      aiConsentKey: '2026-12-01T10:00:00.000',
    });
    await t.pumpWidget(
      _app(
        const Scaffold(body: SingleChildScrollView(child: AiSettingsSection())),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.text('Given on 2026-12-01. Turn off to withdraw consent.'),
      findsOneWidget,
    );
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(find.text('Consent withdrawn'), findsOneWidget);
    expect(
      find.text('Not given. Doctor.AI asks before your first question.'),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(aiConsentKey), isNull);

    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    await t.tap(find.text('I agree'));
    await t.pumpAndSettle();
    expect(prefs.getString(aiConsentKey), isNotNull);
  });

  test('Arabic tab label is «المساعد», English stays Doctor.AI', () {
    expect(lookupAppLocalizations(const Locale('ar')).tabDoctor, 'المساعد');
    expect(lookupAppLocalizations(const Locale('en')).tabDoctor, 'Doctor.AI');
  });
}
