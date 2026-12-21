import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_client.dart';
import 'emergency_detector.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = false,
    this.draft = '',
    this.error = false,
    this.errorDetail,
    this.emergency = EmergencyKind.none,
    this.notConfigured = false,
  });
  final List<ChatMessage> messages;
  final bool loading;

  /// The answer so far while it streams in.
  final String draft;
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
  StreamSubscription<String>? _sub;
  Completer<void>? _done;

  @override
  ChatState build() {
    ref.onDispose(_cancel);
    return const ChatState();
  }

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
    // A broken-off answer is replaced by the new one.
    final messages = [...state.messages];
    if (messages.last.partial) messages.removeLast();
    state = ChatState(
      messages: messages,
      loading: true,
      emergency: state.emergency,
    );
    await _request(client, messages);
  }

  /// Cancels the answer in progress and keeps what arrived, marked stopped.
  void stop() {
    if (!state.loading) return;
    _cancel();
    final text = state.draft.trim();
    state = ChatState(
      messages: [
        ...state.messages,
        if (text.isNotEmpty) ChatMessage('assistant', text, stopped: true),
      ],
      emergency: state.emergency,
    );
  }

  void _cancel() {
    _sub?.cancel();
    _sub = null;
    final d = _done;
    _done = null;
    if (d != null && !d.isCompleted) d.complete();
  }

  Future<void> _request(AiClient client, List<ChatMessage> messages) {
    final prompt = _arabic
        ? baseSystemPrompt + arabicSystemSuffix
        : baseSystemPrompt;
    var recent = messages.length > maxHistoryMessages
        ? messages.sublist(messages.length - maxHistoryMessages)
        : messages;
    // Start the window on a user turn.
    if (recent.isNotEmpty && recent.first.role != 'user') {
      recent = recent.sublist(1);
    }
    final buf = StringBuffer();
    final done = Completer<void>();
    _done = done;
    late final StreamSubscription<String> sub;

    bool current() => ref.mounted && identical(_sub, sub);

    void finish(ChatState next) {
      if (current()) {
        _sub = null;
        _done = null;
        state = next;
      }
      if (!done.isCompleted) done.complete();
    }

    sub = client
        .chat([ChatMessage('system', prompt), ...recent])
        .listen(
          (part) {
            if (!current()) return;
            buf.write(part);
            state = ChatState(
              messages: messages,
              loading: true,
              draft: buf.toString(),
              emergency: state.emergency,
            );
          },
          onDone: () {
            if (!current()) return finish(state);
            final text = buf.toString().trim();
            finish(
              ChatState(
                messages: [...messages, ChatMessage('assistant', text)],
                emergency: state.emergency,
              ),
            );
          },
          onError: (Object e) {
            if (!current()) return finish(state);
            final friendly =
                e is AiException && AiException.friendly.contains(e.message)
                ? e.message
                : null;
            final text = buf.toString().trim();
            finish(
              ChatState(
                messages: [
                  ...messages,
                  if (text.isNotEmpty)
                    ChatMessage('assistant', text, partial: true),
                ],
                error: true,
                errorDetail: friendly,
                emergency: state.emergency,
              ),
            );
          },
          cancelOnError: true,
        );
    _sub = sub;
    return done.future;
  }

  void clear() {
    _cancel();
    state = const ChatState();
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
