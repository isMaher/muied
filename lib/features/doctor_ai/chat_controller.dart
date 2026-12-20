import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_client.dart';
import 'emergency_detector.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = false,
    this.error = false,
    this.errorDetail,
    this.emergency = EmergencyKind.none,
    this.notConfigured = false,
  });
  final List<ChatMessage> messages;
  final bool loading;
  final bool error;

  /// Friendly [AiException] text (bad key, rate limit), else null.
  final String? errorDetail;

  /// Sticky for the conversation; only ever escalates.
  final EmergencyKind emergency;
  final bool notConfigured;
}

/// In-memory chat only; never persisted.
class ChatController extends Notifier<ChatState> {
  bool _arabic = false;

  @override
  ChatState build() => const ChatState();

  Future<void> send(String text, {required bool arabic}) async {
    final t = text.trim();
    if (t.isEmpty || state.loading) return;
    _arabic = arabic;
    final found = detectEmergency(t);
    final emergency = found.index > state.emergency.index
        ? found
        : state.emergency;
    final client = ref.read(aiClientProvider);
    final messages = [...state.messages, ChatMessage('user', t)];
    if (client == null) {
      state = ChatState(
        messages: messages,
        emergency: emergency,
        notConfigured: true,
      );
      return;
    }
    state = ChatState(messages: messages, loading: true, emergency: emergency);
    await _request(client, messages);
  }

  Future<void> retry() async {
    final client = ref.read(aiClientProvider);
    if (client == null || state.loading || state.messages.isEmpty) return;
    state = ChatState(
      messages: state.messages,
      loading: true,
      emergency: state.emergency,
    );
    await _request(client, state.messages);
  }

  Future<void> _request(AiClient client, List<ChatMessage> messages) async {
    final prompt = _arabic
        ? baseSystemPrompt + arabicSystemSuffix
        : baseSystemPrompt;
    try {
      final buf = StringBuffer();
      var recent = messages.length > maxHistoryMessages
          ? messages.sublist(messages.length - maxHistoryMessages)
          : messages;
      // Start the window on a user turn.
      if (recent.isNotEmpty && recent.first.role != 'user') {
        recent = recent.sublist(1);
      }
      await for (final part in client.chat([
        ChatMessage('system', prompt),
        ...recent,
      ])) {
        buf.write(part);
      }
      if (!ref.mounted) return;
      state = ChatState(
        messages: [...messages, ChatMessage('assistant', buf.toString())],
        emergency: state.emergency,
      );
    } catch (e) {
      if (!ref.mounted) return;
      final friendly =
          e is AiException && AiException.friendly.contains(e.message)
          ? e.message
          : null;
      state = ChatState(
        messages: messages,
        error: true,
        errorDetail: friendly,
        emergency: state.emergency,
      );
    }
  }

  void clear() => state = const ChatState();
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
