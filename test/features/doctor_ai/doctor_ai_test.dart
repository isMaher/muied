import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mouid/features/doctor_ai/ai_client.dart';
import 'package:mouid/features/doctor_ai/ai_config.dart';
import 'package:mouid/features/doctor_ai/doctor_ai_page.dart';
import 'package:mouid/features/doctor_ai/emergency_detector.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget app(http.Client client,
    {String endpoint = 'http://x', Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      httpClientProvider.overrideWithValue(client),
      aiConfigProvider.overrideWith(() => _Cfg(endpoint)),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: DoctorAiPage(onOpenSos: () {}),
    ),
  );
}

class _Cfg extends AiConfigNotifier {
  _Cfg(this.e);
  final String e;
  @override
  AiConfig build() => AiConfig(endpoint: e);
}

http.Client okClient(List<http.Request> log) => MockClient((r) async {
      log.add(r);
      return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Drink water'}
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json'});
    });

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('detector catches arabic and english phrases', () {
    expect(looksLikeEmergency('I have CHEST PAIN'), isTrue);
    expect(looksLikeEmergency("I can't breathe"), isTrue);
    expect(looksLikeEmergency('عندي ألم في الصدر'), isTrue);
    expect(looksLikeEmergency('أظن أنها جلطة'), isTrue);
    expect(looksLikeEmergency('I have a headache'), isFalse);
  });

  test('client posts model and messages and parses reply', () async {
    final log = <http.Request>[];
    final c = OpenAiCompatibleClient('http://h:1/', 'medgemma', okClient(log));
    final out = await c.chat(const [ChatMessage('user', 'hi')]).join();
    expect(out, 'Drink water');
    expect(log.single.url.toString(), 'http://h:1/v1/chat/completions');
    final body = jsonDecode(log.single.body);
    expect(body['model'], 'medgemma');
    expect(body['messages'][0], {'role': 'user', 'content': 'hi'});
  });

  testWidgets('disclaimer always visible', (t) async {
    await t.pumpWidget(app(okClient([])));
    expect(find.text('Doctor.AI is not a doctor. It can be wrong. For emergencies call 997.'),
        findsOneWidget);
    await t.pumpWidget(app(okClient([]), endpoint: '', locale: const Locale('ar')));
    await t.pump();
    expect(find.text('Doctor.AI ليس طبيباً وقد يخطئ. في الحالات الطارئة اتصل على 997.'),
        findsOneWidget);
  });

  testWidgets('chat sends and shows reply, clear chat empties', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(app(okClient(log)));
    await t.enterText(find.byType(TextField), 'headache tips');
    await t.tap(find.byIcon(Icons.send));
    await t.pumpAndSettle();
    expect(find.text('Drink water'), findsOneWidget);
    expect(log.length, 1);
    await t.tap(find.text('Clear chat'));
    await t.pump();
    expect(find.text('Drink water'), findsNothing);
  });

  testWidgets('emergency message shows SOS banner', (t) async {
    var opened = false;
    await t.pumpWidget(ProviderScope(
      overrides: [
        httpClientProvider.overrideWithValue(okClient([])),
        aiConfigProvider.overrideWith(() => _Cfg('http://x')),
      ],
      child: MaterialApp(home: DoctorAiPage(onOpenSos: () => opened = true)),
    ));
    await t.enterText(find.byType(TextField), 'I have chest pain');
    await t.tap(find.byIcon(Icons.send));
    await t.pumpAndSettle();
    expect(find.text('This may be an emergency. Call 997 now.'), findsOneWidget);
    await t.tap(find.text('Open SOS'));
    expect(opened, isTrue);
  });

  testWidgets('disabled state when endpoint empty sends nothing', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(app(okClient(log), endpoint: ''));
    expect(find.text('Set up Doctor.AI'), findsOneWidget);
    expect(find.textContaining('ollama pull medgemma'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'ألم في الصدر');
    await t.tap(find.byIcon(Icons.send));
    await t.pumpAndSettle();
    expect(log, isEmpty);
    expect(find.text('This may be an emergency. Call 997 now.'), findsOneWidget);
  });

  testWidgets('network error shows retry message', (t) async {
    final c = MockClient((_) async => throw http.ClientException('down'));
    await t.pumpWidget(app(c));
    await t.enterText(find.byType(TextField), 'hello');
    await t.tap(find.byIcon(Icons.send));
    await t.pumpAndSettle();
    expect(find.textContaining('Could not reach Doctor.AI'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
