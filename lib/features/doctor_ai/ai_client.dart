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
  });
  final String endpoint;
  final String model;
  final String apiKey;
  final http.Client client;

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
          .timeout(const Duration(seconds: 60));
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
      final msg = data['choices'][0]['message'];
      String? text;
      for (final k in ['content', 'reasoning']) {
        final v = msg[k];
        if (v is String && v.trim().isNotEmpty) {
          text = v;
          break;
        }
      }
      if (text == null) throw AiException('Bad response');
      yield text;
    } on AiException {
      rethrow;
    } catch (e) {
      throw AiException(e.toString());
    }
  }
}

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
