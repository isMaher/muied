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
import 'package:mouid/features/doctor_ai/ai_settings_section.dart';
import 'package:mouid/features/doctor_ai/chat_controller.dart';
import 'package:mouid/features/sos/sos_page.dart' show uriLauncherProvider;
import 'package:shared_preferences/shared_preferences.dart';

Widget app(
  http.Client client, {
  String endpoint = 'http://x',
  Locale locale = const Locale('en'),
}) {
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
          'message': {'content': 'Drink water'},
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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
    expect(
      find.text(
        'Doctor.AI is not a doctor. It can be wrong. For emergencies call 997.',
      ),
      findsOneWidget,
    );
    await t.pumpWidget(
      app(okClient([]), endpoint: '', locale: const Locale('ar')),
    );
    await t.pump();
    expect(
      find.text(
        'Doctor.AI ليس طبيباً وقد يخطئ. في الحالات الطارئة اتصل على 997.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('chat sends and shows reply, clear chat empties', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(app(okClient(log)));
    await t.enterText(find.byType(TextField), 'headache tips');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(find.text('Drink water'), findsOneWidget);
    expect(log.length, 1);
    await t.tap(find.text('Clear chat'));
    await t.pump();
    expect(find.text('Drink water'), findsNothing);
  });

  testWidgets('emergency message shows SOS banner', (t) async {
    var opened = false;
    final dialed = <Uri>[];
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          httpClientProvider.overrideWithValue(okClient([])),
          aiConfigProvider.overrideWith(() => _Cfg('http://x')),
          uriLauncherProvider.overrideWithValue((u) async {
            dialed.add(u);
            return true;
          }),
        ],
        child: MaterialApp(home: DoctorAiPage(onOpenSos: () => opened = true)),
      ),
    );
    await t.enterText(find.byType(TextField), 'I have chest pain');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(
      find.text('This may be an emergency. Call 997 now.'),
      findsOneWidget,
    );
    await t.tap(find.text('Call 997'));
    await t.pump();
    expect(dialed.single.toString(), 'tel:997');
    expect(opened, isFalse);
    await t.tap(find.text('Open SOS'));
    expect(opened, isTrue);
  });

  testWidgets('Call 997 shows a message when the dialer fails', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          httpClientProvider.overrideWithValue(okClient([])),
          aiConfigProvider.overrideWith(() => _Cfg('http://x')),
          uriLauncherProvider.overrideWithValue((_) async => false),
        ],
        child: MaterialApp(home: DoctorAiPage(onOpenSos: () {})),
      ),
    );
    await t.enterText(find.byType(TextField), 'chest pain');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Call 997'));
    await t.pump();
    expect(find.text('Could not start the call'), findsOneWidget);
  });

  testWidgets('self-harm message shows the supportive banner', (t) async {
    await t.pumpWidget(app(okClient([])));
    await t.enterText(find.byType(TextField), 'I want to die');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(find.textContaining('Talk to someone you trust'), findsOneWidget);
    expect(find.text('This may be an emergency. Call 997 now.'), findsNothing);
    expect(find.text('Call 997'), findsOneWidget);
    expect(find.text('Open SOS'), findsOneWidget);
  });

  testWidgets('disabled state when endpoint empty sends nothing', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(app(okClient(log), endpoint: ''));
    expect(find.text('Set up Doctor.AI'), findsOneWidget);
    expect(
      find.text('Create a free account at openrouter.ai.'),
      findsOneWidget,
    );
    expect(find.textContaining('Your records are not sent'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'ألم في الصدر');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(log, isEmpty);
    expect(
      find.text('This may be an emergency. Call 997 now.'),
      findsOneWidget,
    );
  });

  testWidgets('network error shows retry message', (t) async {
    final c = MockClient((_) async => throw http.ClientException('down'));
    await t.pumpWidget(app(c));
    await t.enterText(find.byType(TextField), 'hello');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(find.textContaining('Could not reach Doctor.AI'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  test('sends system prompt plus the last 12 messages only', () async {
    final sent = <List<ChatMessage>>[];
    final c = ProviderContainer(
      overrides: [aiClientProvider.overrideWithValue(_LogClient(sent))],
    );
    addTearDown(c.dispose);
    final chat = c.read(chatControllerProvider.notifier);
    for (var i = 0; i < 10; i++) {
      await chat.send('q$i', arabic: false);
    }
    final last = sent.last;
    expect(last.first.role, 'system');
    expect(last.length, 1 + maxHistoryMessages - 1);
    expect(last[1].role, 'user');
    expect(last.last.content, 'q9');
    expect(last.any((m) => m.content == 'q0'), isFalse);
  });

  testWidgets('timeout shows a friendly message', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          aiConfigProvider.overrideWith(() => _Cfg('http://x')),
          aiClientProvider.overrideWithValue(_FailClient()),
        ],
        child: MaterialApp(home: DoctorAiPage(onOpenSos: () {})),
      ),
    );
    await t.enterText(find.byType(TextField), 'hello');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pumpAndSettle();
    expect(find.textContaining('took too long'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('starter prompt sends it', (t) async {
    final log = <http.Request>[];
    await t.pumpWidget(app(okClient(log)));
    await t.tap(find.text('What does a CBC test measure?'));
    await t.pumpAndSettle();
    expect(log.length, 1);
    expect(find.text('Drink water'), findsOneWidget);
  });

  testWidgets('send disabled when empty', (t) async {
    await t.pumpWidget(app(okClient([])));
    expect(t.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
    await t.enterText(find.byType(TextField), 'hi');
    await t.pump();
    await t.pump();
    expect(t.widget<IconButton>(find.byType(IconButton)).onPressed, isNotNull);
  });

  group('ar 360x690 no overflow', () {
    Future<void> size(WidgetTester t) async {
      t.view.physicalSize = const Size(360, 690);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    testWidgets('empty', (t) async {
      await size(t);
      await t.pumpWidget(app(okClient([]), locale: const Locale('ar')));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('ماذا يقيس تحليل الدم الشامل (CBC)؟'), findsOneWidget);
    });

    testWidgets('conversation with emergency', (t) async {
      await size(t);
      await t.pumpWidget(app(okClient([]), locale: const Locale('ar')));
      await t.enterText(find.byType(TextField), 'عندي ألم في الصدر');
      await t.pump();
      await t.tap(find.byType(IconButton));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Drink water'), findsOneWidget);
      expect(find.text('اتصل 997'), findsOneWidget);
    });

    testWidgets('setup', (t) async {
      await size(t);
      await t.pumpWidget(
        app(okClient([]), endpoint: '', locale: const Locale('ar')),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('إعداد Doctor.AI'), findsOneWidget);
    });
  });

  group('api key', () {
    Future<http.Request> send(String endpoint, String key) async {
      final log = <http.Request>[];
      await OpenAiCompatibleClient(
        endpoint,
        'm',
        okClient(log),
        apiKey: key,
      ).chat(const [ChatMessage('user', 'hi')]).join();
      return log.single;
    }

    test('sends bearer and openrouter headers when key set', () async {
      final r = await send('https://openrouter.ai/api', 'sk-1');
      expect(r.url.toString(), 'https://openrouter.ai/api/v1/chat/completions');
      expect(r.headers['Authorization'], 'Bearer sk-1');
      expect(r.headers['HTTP-Referer'], 'https://github.com/isMaher/muied');
      expect(r.headers['X-Title'], 'Muied');
    });

    test(
      'no auth header without key; no openrouter headers elsewhere',
      () async {
        final r = await send('http://h:1', '');
        expect(r.headers.containsKey('Authorization'), isFalse);
        expect(r.headers.containsKey('HTTP-Referer'), isFalse);
        expect(r.headers.containsKey('X-Title'), isFalse);
        final r2 = await send('http://h:1', 'k');
        expect(r2.headers.containsKey('X-Title'), isFalse);
      },
    );

    test('key goes only to https openrouter', () async {
      for (final e in [
        'http://h:1',
        'http://10.0.2.2:11434',
        'https://my-server.example',
        'http://openrouter.ai/api',
        'https://openrouter.ai.evil.example/api',
      ]) {
        final r = await send(e, 'sk-1');
        expect(r.headers.containsKey('Authorization'), isFalse, reason: e);
      }
      final ok = await send('https://openrouter.ai/api', 'sk-1');
      expect(ok.headers['Authorization'], 'Bearer sk-1');
      expect(canSendApiKey('https://openrouter.ai/api'), isTrue);
      expect(canSendApiKey('HTTP://openrouter.ai/api'), isFalse);
    });

    test('maps 401, 403 and 429 to friendly errors', () async {
      Future<String> msg(int code) async {
        final c = MockClient((_) async => http.Response('{}', code));
        try {
          await OpenAiCompatibleClient(
            'http://h',
            'm',
            c,
          ).chat(const [ChatMessage('user', 'hi')]).join();
        } on AiException catch (e) {
          return e.message;
        }
        return '';
      }

      expect(await msg(401), 'API key is missing or invalid');
      expect(await msg(403), 'API key is missing or invalid');
      expect(await msg(429), 'Free limit reached, try again later');
      expect(await msg(500), 'HTTP 500');
    });

    test('shows only final content, never reasoning', () async {
      Future<String> run(Map<String, dynamic> m) async {
        final c = MockClient((r) async {
          expect(jsonDecode(r.body)['max_tokens'], 1200);
          return http.Response(
            jsonEncode({
              'choices': [
                {'message': m},
              ],
            }),
            200,
          );
        });
        try {
          return await OpenAiCompatibleClient(
            'http://h',
            'm',
            c,
          ).chat(const [ChatMessage('user', 'hi')]).join();
        } on AiException catch (e) {
          return 'ERR ${e.message}';
        }
      }

      expect(
        await run({'content': 'Rest well', 'reasoning': 'secret'}),
        'Rest well',
      );
      expect(
        await run({'content': null, 'reasoning': 'thought'}),
        'ERR ${AiException.emptyAnswer}',
      );
      expect(
        await run({'content': '<think>plan</think>\n\nDrink water'}),
        'Drink water',
      );
      expect(
        await run({'content': '<think>cut off by the limit'}),
        'ERR ${AiException.emptyAnswer}',
      );
      expect(await run({'content': ''}), 'ERR ${AiException.emptyAnswer}');
    });

    test('stripThinking', () {
      expect(stripThinking('<think>a</think>b<think>c</think> d'), 'b d');
      expect(stripThinking('<thinking>x\ny</thinking>Answer'), 'Answer');
      expect(stripThinking('plain'), 'plain');
    });

    test('timeout becomes a friendly error', () async {
      final c = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });
      final client = OpenAiCompatibleClient(
        'http://h',
        'm',
        c,
        timeout: const Duration(milliseconds: 10),
      );
      await expectLater(
        client.chat(const [ChatMessage('user', 'hi')]).join(),
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            AiException.timedOut,
          ),
        ),
      );
    });

    test('configured logic', () {
      expect(const AiConfig().isConfigured, isFalse);
      expect(const AiConfig(apiKey: 'k').isConfigured, isTrue);
      expect(
        const AiConfig(endpoint: 'http://10.0.2.2:11434').isConfigured,
        isTrue,
      );
      expect(const AiConfig(endpoint: '').isConfigured, isFalse);
      expect(const AiConfig(endpoint: '', apiKey: 'k').isConfigured, isFalse);
    });

    test('key goes to secure store, not shared_preferences', () async {
      final store = FakeSecretStore();
      final c = ProviderContainer(
        overrides: [secretStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      await c
          .read(aiConfigProvider.notifier)
          .save('https://openrouter.ai/api', '', apiKey: ' sk-secret ');
      expect(store.data[aiApiKeyKey], 'sk-secret');
      expect(c.read(aiConfigProvider).apiKey, 'sk-secret');
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().any(
          (k) => prefs.get(k).toString().contains('sk-secret'),
        ),
        isFalse,
      );
      expect(prefs.getString(aiModelKey), defaultAiModel);
      await c.read(aiConfigProvider.notifier).removeKey();
      expect(store.data, isEmpty);
      expect(c.read(aiConfigProvider).isConfigured, isFalse);
    });

    testWidgets('settings field is obscured, toggles, and removes key', (
      t,
    ) async {
      final store = FakeSecretStore()..data[aiApiKeyKey] = 'sk-x';
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            secretStoreProvider.overrideWithValue(store),
            aiConfigProvider.overrideWith(() => _KeyCfg()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: AiSettingsSection()),
            ),
          ),
        ),
      );
      await t.pump();
      bool obscured() => t
          .widget<EditableText>(
            find.descendant(
              of: find.widgetWithText(TextField, 'Access key'),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;
      expect(obscured(), isTrue);
      await t.tap(find.byIcon(Icons.visibility_outlined));
      await t.pump();
      expect(obscured(), isFalse);
      await t.tap(find.text('Remove key'));
      await t.pumpAndSettle();
      expect(store.data, isEmpty);
      expect(find.text('Key removed'), findsOneWidget);
    });
  });
}

class _LogClient implements AiClient {
  _LogClient(this.sent);
  final List<List<ChatMessage>> sent;
  @override
  Stream<String> chat(List<ChatMessage> history) async* {
    sent.add(history);
    yield 'ok';
  }
}

class _FailClient implements AiClient {
  @override
  Stream<String> chat(List<ChatMessage> history) =>
      Stream.error(AiException(AiException.timedOut));
}

class _KeyCfg extends AiConfigNotifier {
  @override
  AiConfig build() => const AiConfig(apiKey: 'sk-x');
}

class FakeSecretStore implements SecretStore {
  final data = <String, String>{};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<void> delete(String key) async => data.remove(key);
}
