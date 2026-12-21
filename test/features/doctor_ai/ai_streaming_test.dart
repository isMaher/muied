import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mouid/features/doctor_ai/ai_client.dart';
import 'package:mouid/features/doctor_ai/ai_config.dart';
import 'package:mouid/features/doctor_ai/chat_controller.dart';
import 'package:mouid/features/doctor_ai/doctor_ai_page.dart';
import 'package:mouid/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers every request with a stream the test feeds chunk by chunk.
class FakeStreamClient extends http.BaseClient {
  FakeStreamClient({this.status = 200});
  final int status;
  final requests = <http.BaseRequest>[];
  final bodies = <Map<String, dynamic>>[];
  final _ctls = <StreamController<List<int>>>[];
  var aborts = 0;
  var cancels = 0;

  StreamController<List<int>> get ctl => _ctls.last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    requests.add(r);
    bodies.add(jsonDecode(await r.finalize().bytesToString()));
    if (r is http.Abortable) r.abortTrigger?.then((_) => aborts++);
    final c = StreamController<List<int>>(onCancel: () => cancels++);
    _ctls.add(c);
    return http.StreamedResponse(c.stream, status);
  }

  void add(String s) => ctl.add(utf8.encode(s));
  Future<void> end() => ctl.close();
}

String sse(String text) =>
    'data: ${jsonEncode({
      'choices': [
        {
          'delta': {'content': text},
        },
      ],
    })}\n\n';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

OpenAiCompatibleClient client(
  http.Client c, {
  String endpoint = 'https://openrouter.ai/api',
  Duration timeout = const Duration(seconds: 5),
  Duration maxDuration = const Duration(minutes: 1),
}) => OpenAiCompatibleClient(
  endpoint,
  'm',
  c,
  apiKey: 'sk-1',
  timeout: timeout,
  maxDuration: maxDuration,
);

const hi = [ChatMessage('user', 'hi')];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('SSE', () {
    test('parses split lines, skips comments, stops at [DONE]', () async {
      final fake = FakeStreamClient();
      final parts = <String>[];
      final done = client(fake).chat(hi).forEach(parts.add);
      await settle();
      final first = sse('Hello');
      fake.add(first.substring(0, 20));
      fake.add(first.substring(20));
      fake.add(': OPENROUTER PROCESSING\n\n');
      // A multi-byte letter split between two network chunks.
      final ar = utf8.encode(sse(' عالم'));
      fake.ctl.add(ar.sublist(0, ar.length - 6));
      fake.ctl.add(ar.sublist(ar.length - 6));
      fake.add('data: [DONE]\n\n');
      fake.add(sse('after done'));
      await done;
      await settle();
      expect(parts, ['Hello', ' عالم']);
      expect(fake.aborts, 1);
      final r = fake.requests.single;
      expect(r.url.toString(), 'https://openrouter.ai/api/v1/chat/completions');
      expect(r.headers['Authorization'], 'Bearer sk-1');
      expect(r.headers['Accept'], 'text/event-stream');
      expect(fake.bodies.single['stream'], isTrue);
      expect(fake.bodies.single['max_tokens'], 1200);
    });

    test('a stream that ends without [DONE] still finishes', () async {
      final fake = FakeStreamClient();
      final out = client(fake).chat(hi).join();
      await settle();
      fake.add(sse('A'));
      fake.add(sse('B'));
      await fake.end();
      expect(await out, 'AB');
    });

    test('parseStreamLine', () {
      expect(parseStreamLine(''), isNull);
      expect(parseStreamLine(': OPENROUTER PROCESSING'), isNull);
      expect(parseStreamLine('event: message'), isNull);
      expect(parseStreamLine('data: [DONE]')!.done, isTrue);
      expect(parseStreamLine(sse('x').trim())!.text, 'x');
      expect(
        () => parseStreamLine('data: {"error":{"message":"overloaded"}}'),
        throwsA(isA<AiException>()),
      );
    });
  });

  group('think stripping across chunks', () {
    test('hides text inside an open think block until it closes', () async {
      final fake = FakeStreamClient();
      final parts = <String>[];
      final done = client(fake).chat(hi).forEach(parts.add);
      await settle();
      for (final c in [
        '<thi',
        'nk>secret',
        ' plan</th',
        'ink>\n\nDrink',
        ' water',
      ]) {
        fake.add(sse(c));
      }
      fake.add('data: [DONE]\n\n');
      await done;
      expect(parts.join(), 'Drink water');
      expect(
        parts.any((p) => p.contains('secret') || p.contains('<')),
        isFalse,
      );
    });

    test('an answer that is only an unclosed think block is empty', () async {
      final fake = FakeStreamClient();
      final out = client(fake).chat(hi).join();
      await settle();
      fake.add(sse('<thinking>cut off'));
      fake.add(sse(' by the limit'));
      await fake.end();
      await expectLater(
        out,
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            AiException.emptyAnswer,
          ),
        ),
      );
    });

    test('ThinkFilter keeps other angle brackets', () {
      final f = ThinkFilter();
      final out = [
        f.add('a <b'),
        f.add('> c <'),
        f.add('3 <thin'),
        f.add('king>x</thinking> d'),
        f.close(),
      ].join();
      expect(out, 'a <b> c <3  d');
    });
  });

  test('Ollama uses /api/chat with NDJSON', () async {
    final fake = FakeStreamClient();
    final out = client(fake, endpoint: 'http://10.0.2.2:11434').chat(hi).join();
    await settle();
    fake.add(
      '{"message":{"role":"assistant","content":"Rest"},"done":false}\n',
    );
    fake.add('{"message":{"role":"assistant","content":" well"},"do');
    fake.add('ne":false}\n{"message":{"content":""},"done":true}\n');
    expect(await out, 'Rest well');
    final r = fake.requests.single;
    expect(r.url.toString(), 'http://10.0.2.2:11434/api/chat');
    expect(r.headers.containsKey('Authorization'), isFalse);
    expect(fake.bodies.single['stream'], isTrue);
    expect(fake.bodies.single['options'], {'num_predict': 1200});
  });

  group('timeouts', () {
    test('idle timeout between chunks', () async {
      final fake = FakeStreamClient();
      final parts = <String>[];
      Object? error;
      final done = Completer<void>();
      client(fake, timeout: const Duration(milliseconds: 60))
          .chat(hi)
          .listen(
            parts.add,
            onError: (Object e) => error = e,
            onDone: done.complete,
          );
      await settle();
      fake.add(sse('Partial'));
      await done.future;
      await settle();
      expect(parts, ['Partial']);
      expect((error as AiException).message, AiException.timedOut);
      expect(fake.aborts, 1);
    });

    test('overall cap even while chunks keep coming', () async {
      final fake = FakeStreamClient();
      final out = client(
        fake,
        timeout: const Duration(milliseconds: 200),
        maxDuration: const Duration(milliseconds: 80),
      ).chat(hi).join();
      await settle();
      final feeder = Timer.periodic(
        const Duration(milliseconds: 10),
        (_) => fake.add(sse('x')),
      );
      addTearDown(feeder.cancel);
      await expectLater(
        out,
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            AiException.timedOut,
          ),
        ),
      );
    });
  });

  group('controller', () {
    ProviderContainer container(FakeStreamClient fake, {Duration? timeout}) {
      final c = ProviderContainer(
        overrides: [
          aiClientProvider.overrideWithValue(
            client(fake, timeout: timeout ?? const Duration(seconds: 5)),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('draft grows, then becomes the answer', () async {
      final fake = FakeStreamClient();
      final c = container(fake);
      final sent = c
          .read(chatControllerProvider.notifier)
          .send('headache', arabic: false);
      await settle();
      fake.add(sse('Drink'));
      await settle();
      expect(c.read(chatControllerProvider).loading, isTrue);
      expect(c.read(chatControllerProvider).draft, 'Drink');
      fake.add(sse(' water'));
      await settle();
      expect(c.read(chatControllerProvider).draft, 'Drink water');
      fake.add('data: [DONE]\n\n');
      await sent;
      final s = c.read(chatControllerProvider);
      expect(s.loading, isFalse);
      expect(s.messages.last.content, 'Drink water');
      expect(s.messages.last.stopped, isFalse);
    });

    test('stop cancels the request and keeps partial text', () async {
      final fake = FakeStreamClient();
      final c = container(fake);
      final sent = c
          .read(chatControllerProvider.notifier)
          .send('headache', arabic: false);
      await settle();
      fake.add(sse('Drink'));
      await settle();
      c.read(chatControllerProvider.notifier).stop();
      await sent;
      await settle();
      expect(fake.cancels, 1);
      expect(fake.aborts, 1);
      fake.add(sse(' later'));
      await settle();
      final s = c.read(chatControllerProvider);
      expect(s.loading, isFalse);
      expect(s.error, isFalse);
      expect(s.messages.last.content, 'Drink');
      expect(s.messages.last.stopped, isTrue);
    });

    test('error mid-stream keeps partial text; retry replaces it', () async {
      final fake = FakeStreamClient();
      final c = container(fake);
      final ctl = c.read(chatControllerProvider.notifier);
      final sent = ctl.send('headache', arabic: false);
      await settle();
      fake.add(sse('Drink'));
      fake.add('data: {"error":{"message":"overloaded"}}\n\n');
      await sent;
      var s = c.read(chatControllerProvider);
      expect(s.error, isTrue);
      expect(s.messages.last.content, 'Drink');
      expect(s.messages.last.partial, isTrue);

      final again = ctl.retry();
      await settle();
      // The broken-off answer is not sent back as history.
      final history = fake.bodies.last['messages'] as List;
      expect(history.last, {'role': 'user', 'content': 'headache'});
      fake.add(sse('Drink water'));
      await fake.end();
      await again;
      s = c.read(chatControllerProvider);
      expect(s.error, isFalse);
      expect(s.messages.map((m) => m.content), ['headache', 'Drink water']);
    });

    test('idle timeout mid-stream keeps partial text', () async {
      final fake = FakeStreamClient();
      final c = container(fake, timeout: const Duration(milliseconds: 60));
      final sent = c
          .read(chatControllerProvider.notifier)
          .send('hello', arabic: false);
      await settle();
      fake.add(sse('Half'));
      await sent;
      final s = c.read(chatControllerProvider);
      expect(s.error, isTrue);
      expect(s.errorDetail, AiException.timedOut);
      expect(s.messages.last.content, 'Half');
    });
  });

  testWidgets('bubble grows, Stop keeps text, one announcement', (t) async {
    final fake = FakeStreamClient();
    final announced = <String>[];
    t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (msg) async {
        final m = msg as Map;
        if (m['type'] == 'announce') {
          announced.add((m['data'] as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          httpClientProvider.overrideWithValue(fake),
          aiConfigProvider.overrideWith(_Cfg.new),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DoctorAiPage(onOpenSos: () {}),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'tips for sleep');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pump();
    fake.add(sse('Keep'));
    await t.pump();
    await t.pump();
    expect(find.text('Keep'), findsOneWidget);
    fake.add(sse(' a routine'));
    await t.pump();
    await t.pump();
    expect(find.text('Keep a routine'), findsOneWidget);
    expect(announced, isEmpty);
    expect(find.byTooltip('Stop'), findsOneWidget);

    await t.tap(find.byIcon(Icons.stop_rounded));
    await t.pump();
    expect(find.text('Keep a routine'), findsOneWidget);
    expect(find.textContaining('Stopped'), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(announced, hasLength(1));

    await t.enterText(find.byType(TextField), 'and naps?');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pump();
    for (final w in ['Short', ' naps', ' help']) {
      fake.add(sse(w));
      await t.pump();
      await t.pump();
    }
    expect(announced, hasLength(1));
    fake.add('data: [DONE]\n\n');
    await t.pumpAndSettle();
    expect(find.text('Short naps help'), findsOneWidget);
    expect(announced, hasLength(2));
    expect(announced.last, 'Short naps help');
  });

  testWidgets('error mid-stream shows partial text and Retry', (t) async {
    final fake = FakeStreamClient();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          httpClientProvider.overrideWithValue(fake),
          aiConfigProvider.overrideWith(_Cfg.new),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DoctorAiPage(onOpenSos: () {}),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'hello');
    await t.pump();
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pump();
    fake.add(sse('Half an'));
    await t.pump();
    fake.ctl.addError(http.ClientException('reset'));
    await t.pumpAndSettle();
    expect(find.text('Half an'), findsOneWidget);
    expect(find.textContaining("Doctor.AI isn't answering"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _Cfg extends AiConfigNotifier {
  @override
  AiConfig build() => const AiConfig(endpoint: 'http://x');
}
