import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'ai_config.dart';

class ChatMessage {
  const ChatMessage(this.role, this.content);
  final String role; // system | user | assistant
  final String content;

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
  Stream<String> chat(List<ChatMessage> history);
}

class OpenAiCompatibleClient implements AiClient {
  OpenAiCompatibleClient(
    this.endpoint,
    this.model,
    this.client, {
    this.apiKey = '',
    this.timeout = const Duration(seconds: 60),
  });
  final String endpoint;
  final String model;
  final String apiKey;
  final http.Client client;
  final Duration timeout;

  @override
  Stream<String> chat(List<ChatMessage> history) async* {
    final base = endpoint.replaceAll(RegExp(r'/+$'), '');
    try {
      final res = await client
          .post(
            Uri.parse('$base/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              if (apiKey.trim().isNotEmpty && canSendApiKey(base))
                'Authorization': 'Bearer ${apiKey.trim()}',
              if (isOpenRouter(base)) ...{
                'HTTP-Referer': 'https://github.com/isMaher/muied',
                'X-Title': 'Muied',
              },
            },
            body: jsonEncode({
              'model': model,
              'messages': history.map((m) => m.toJson()).toList(),
              'stream': false,
              'max_tokens': 1200,
            }),
          )
          .timeout(timeout);
      if (res.statusCode == 401 || res.statusCode == 403) {
        throw AiException(AiException.invalidKey);
      }
      if (res.statusCode == 429) {
        throw AiException(AiException.rateLimited);
      }
      if (res.statusCode != 200) {
        throw AiException('HTTP ${res.statusCode}');
      }
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final content = data['choices'][0]['message']['content'];
      // Only the final answer is shown; the model's reasoning never is.
      final text = content is String ? stripThinking(content) : '';
      if (text.isEmpty) throw AiException(AiException.emptyAnswer);
      yield text;
    } on AiException {
      rethrow;
    } on TimeoutException {
      throw AiException(AiException.timedOut);
    } catch (e) {
      throw AiException(e.toString());
    }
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
