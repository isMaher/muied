import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'ai_config.dart';

class ChatMessage {
  const ChatMessage(
    this.role,
    this.content, {
    this.stopped = false,
    this.partial = false,
  });
  final String role; // system | user | assistant
  final String content;

  /// The user pressed Stop before the answer finished.
  final bool stopped;

  /// The answer broke off with an error; Retry replaces it.
  final bool partial;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

class AiException implements Exception {
  AiException(this.message);
  final String message;
  static const invalidKey = 'API key is missing or invalid';
  static const rateLimited = 'Free limit reached, try again later';
  static const timedOut = 'Doctor.AI took too long to answer';
  static const emptyAnswer = 'Doctor.AI sent no answer';

  /// Messages the chat shows as they are (translated), not as a generic error.
  static const friendly = {invalidKey, rateLimited, timedOut, emptyAnswer};
  @override
  String toString() => 'AiException: $message';
}

abstract class AiClient {
  /// Streams the visible answer piece by piece. Cancelling the subscription
  /// aborts the request.
  Stream<String> chat(List<ChatMessage> history);
}

/// Ollama's own API (`/api/chat`, NDJSON) is used for its default port.
bool isOllamaNative(String endpoint) =>
    Uri.tryParse(endpoint.trim())?.port == 11434;

class OpenAiCompatibleClient implements AiClient {
  OpenAiCompatibleClient(
    this.endpoint,
    this.model,
    this.client, {
    this.apiKey = '',
    this.timeout = const Duration(seconds: 60),
    this.maxDuration = const Duration(minutes: 3),
  });
  final String endpoint;
  final String model;
  final String apiKey;
  final http.Client client;

  /// Longest wait for the first byte and between two chunks.
  final Duration timeout;

  /// Cap on the whole answer.
  final Duration maxDuration;

  @override
  Stream<String> chat(List<ChatMessage> history) {
    final base = endpoint.replaceAll(RegExp(r'/+$'), '');
    final ollama = isOllamaNative(base);
    // Completing this aborts the HTTP request.
    final abort = Completer<void>();
    final req =
        http.AbortableRequest(
            'POST',
            Uri.parse(ollama ? '$base/api/chat' : '$base/v1/chat/completions'),
            abortTrigger: abort.future,
          )
          ..headers.addAll({
            'Content-Type': 'application/json',
            'Accept': ollama ? 'application/x-ndjson' : 'text/event-stream',
            if (apiKey.trim().isNotEmpty && canSendApiKey(base))
              'Authorization': 'Bearer ${apiKey.trim()}',
            if (isOpenRouter(base)) ...{
              'HTTP-Referer': 'https://github.com/isMaher/muied',
              'X-Title': 'Muied',
            },
          })
          ..body = jsonEncode({
            'model': model,
            'messages': history.map((m) => m.toJson()).toList(),
            'stream': true,
            if (ollama)
              'options': {'num_predict': 1200}
            else
              'max_tokens': 1200,
          });

    final out = StreamController<String>();
    final filter = ThinkFilter();
    StreamSubscription<String>? lines;
    Timer? cap, idle;
    var any = false;
    var ended = false;

    void end() {
      ended = true;
      cap?.cancel();
      idle?.cancel();
      if (!abort.isCompleted) abort.complete();
      lines?.cancel();
      lines = null;
      out.close();
    }

    void fail(Object e) {
      if (ended) return;
      out.addError(switch (e) {
        AiException() => e,
        TimeoutException() => AiException(AiException.timedOut),
        _ => AiException(e.toString()),
      });
      end();
    }

    void finish() {
      if (ended) return;
      final rest = filter.close();
      if (rest.isNotEmpty) {
        any = true;
        out.add(rest);
      }
      if (!any) return fail(AiException(AiException.emptyAnswer));
      end();
    }

    void onLine(String line) {
      if (ended) return;
      try {
        final event = parseStreamLine(line);
        if (event == null) return;
        // Only the final answer is shown; the model's reasoning never is.
        final text = filter.add(event.text);
        if (text.isNotEmpty) {
          any = true;
          out.add(text);
        }
        if (event.done) finish();
      } catch (e) {
        fail(e);
      }
    }

    // Restarted by every chunk, so it fires only when the server goes quiet.
    void arm() {
      idle?.cancel();
      idle = Timer(timeout, () => fail(TimeoutException('idle')));
    }

    Future<void> start() async {
      cap = Timer(maxDuration, () => fail(TimeoutException('total')));
      arm();
      final http.StreamedResponse res;
      try {
        res = await client.send(req);
      } catch (e) {
        return fail(e);
      }
      if (ended) {
        res.stream.listen(null).cancel();
        return;
      }
      final code = res.statusCode;
      if (code != 200) {
        res.stream.listen(null).cancel();
        return fail(
          AiException(switch (code) {
            401 || 403 => AiException.invalidKey,
            429 => AiException.rateLimited,
            _ => 'HTTP $code',
          }),
        );
      }
      arm();
      lines = res.stream
          .map((chunk) {
            arm();
            return chunk;
          })
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(onLine, onError: fail, onDone: finish, cancelOnError: true);
    }

    out
      ..onListen = start
      ..onPause = (() => lines?.pause())
      ..onResume = (() => lines?.resume())
      // Cancelling the answer closes the connection at once.
      ..onCancel = () {
        if (!ended) end();
      };
    return out.stream;
  }
}

/// One parsed line of a streamed answer.
class StreamEvent {
  const StreamEvent(this.text, {this.done = false});
  final String text;
  final bool done;
}

/// Parses one line of an OpenAI-style SSE stream (`data: {...}`, `: comment`,
/// `data: [DONE]`) or of Ollama's NDJSON stream (`{"message":…,"done":…}`).
/// Returns null for lines with nothing to show. Throws [AiException] for an
/// error sent inside the stream.
StreamEvent? parseStreamLine(String raw) {
  final line = raw.trim();
  if (line.isEmpty || line.startsWith(':')) return null;
  String json;
  if (line.startsWith('data:')) {
    json = line.substring(5).trim();
    if (json == '[DONE]') return const StreamEvent('', done: true);
  } else if (line.startsWith('{')) {
    json = line;
  } else {
    return null; // event:, id:, retry: and anything unknown
  }
  final Object? data;
  try {
    data = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (data is! Map) return null;
  final error = data['error'];
  if (error != null) {
    final msg = error is Map ? error['message'] : error;
    throw AiException(msg?.toString() ?? 'stream error');
  }
  var text = '';
  final choices = data['choices'];
  if (choices is List && choices.isNotEmpty && choices.first is Map) {
    final c = choices.first as Map;
    final delta = c['delta'] ?? c['message'];
    if (delta is Map && delta['content'] is String) text = delta['content'];
  }
  final message = data['message'];
  if (message is Map && message['content'] is String) {
    text = message['content'];
  }
  return StreamEvent(text, done: data['done'] == true);
}

/// Hides `<think>…</think>` (and `<thinking>`) blocks in a streamed answer,
/// even when a tag is split across chunks. Text inside an open block stays
/// hidden until it closes, and is dropped if it never does. Leading blank
/// space of the answer is dropped too.
class ThinkFilter {
  static const _open = ['<thinking>', '<think>'];
  static const _close = ['</thinking>', '</think>'];
  var _pending = '';
  var _inThink = false;
  var _started = false;

  /// Adds a chunk and returns the text that can be shown now.
  String add(String chunk) {
    _pending += chunk;
    final out = StringBuffer();
    while (_pending.isNotEmpty) {
      if (_inThink) {
        final (i, tag) = _find(_pending, _close);
        if (i < 0) {
          // Keep only what may be the start of a closing tag.
          const keep = 10; // '</thinking>'.length - 1
          if (_pending.length > keep) {
            _pending = _pending.substring(_pending.length - keep);
          }
          break;
        }
        _pending = _pending.substring(i + tag.length);
        _inThink = false;
      } else {
        final (i, tag) = _find(_pending, _open);
        if (i >= 0) {
          out.write(_pending.substring(0, i));
          _pending = _pending.substring(i + tag.length);
          _inThink = true;
          continue;
        }
        final hold = _partialTagStart(_pending);
        out.write(_pending.substring(0, hold));
        _pending = _pending.substring(hold);
        break;
      }
    }
    return _emit(out.toString());
  }

  /// Ends the stream and returns any held text.
  String close() {
    final rest = _inThink ? '' : _pending;
    _pending = '';
    _inThink = false;
    return _emit(rest);
  }

  String _emit(String s) {
    if (_started) return s;
    final t = s.trimLeft();
    if (t.isNotEmpty) _started = true;
    return t;
  }

  static (int, String) _find(String s, List<String> tags) {
    var best = -1;
    var bestTag = '';
    for (final t in tags) {
      final i = s.indexOf(t);
      if (i >= 0 && (best < 0 || i < best)) {
        best = i;
        bestTag = t;
      }
    }
    return (best, bestTag);
  }

  /// Index where a possibly unfinished opening tag starts at the end of [s],
  /// or `s.length` when there is none.
  static int _partialTagStart(String s) {
    final from = s.length > 9 ? s.length - 9 : 0;
    for (var i = from; i < s.length; i++) {
      if (s.codeUnitAt(i) != 0x3C) continue; // '<'
      final tail = s.substring(i);
      if (_open.any((t) => t.startsWith(tail))) return i;
    }
    return s.length;
  }
}

/// Removes `<think>…</think>` blocks (and an unclosed one cut off by the token
/// limit) that some models put inside the answer.
String stripThinking(String text) => text
    .replaceAll(RegExp(r'<think(ing)?>[\s\S]*?</think(ing)?>'), '')
    .replaceAll(RegExp(r'<think(ing)?>[\s\S]*$'), '')
    .trim();

/// How many recent chat messages go with each request.
const maxHistoryMessages = 12;

final httpClientProvider = Provider<http.Client>((ref) {
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

final aiClientProvider = Provider<AiClient?>((ref) {
  final cfg = ref.watch(aiConfigProvider);
  if (!cfg.isConfigured) return null;
  return OpenAiCompatibleClient(
    cfg.endpoint,
    cfg.model,
    ref.watch(httpClientProvider),
    apiKey: cfg.apiKey,
  );
});

const baseSystemPrompt =
    'You are Doctor.AI, a health information assistant. Answer only health '
    'questions, briefly, in the same language as the user. Always remind the '
    'user that you are not a doctor. For emergencies tell them to call 997 '
    'immediately. For anything unrelated to health, politely refuse.';
const arabicSystemSuffix = ' The answer must be in Arabic.';
