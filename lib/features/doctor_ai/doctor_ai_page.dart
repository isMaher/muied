import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'ai_client.dart';
import 'ai_config.dart';
import 'ai_settings_section.dart';
import 'chat_controller.dart';
import 'doctor_ai_strings.dart';

class DoctorAiPage extends ConsumerStatefulWidget {
  const DoctorAiPage({super.key, this.onOpenSos});

  /// Called by the SOS banner button. Defaults to `context.go('/more/sos')`.
  final VoidCallback? onOpenSos;

  @override
  ConsumerState<DoctorAiPage> createState() => _DoctorAiPageState();
}

class _DoctorAiPageState extends ConsumerState<DoctorAiPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    ref.read(chatControllerProvider.notifier).send(text, arabic: arabic);
  }

  void _openSos() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      context.go('/more/sos');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = DoctorAiStrings.of(context);
    final cfg = ref.watch(aiConfigProvider);
    final chat = ref.watch(chatControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final configured = cfg.endpoint.trim().isNotEmpty;

    ref.listen(chatControllerProvider, (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(s.title),
        actions: [
          if (chat.messages.isNotEmpty)
            TextButton(
              onPressed: () =>
                  ref.read(chatControllerProvider.notifier).clear(),
              child: Text(s.clearChat),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: scheme.surfaceContainerHighest,
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
              child: Text(s.disclaimer,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            if (chat.emergency)
              Container(
                width: double.infinity,
                color: scheme.errorContainer,
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(s.sosBanner,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: scheme.onErrorContainer)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          elevation: 0,
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError),
                      onPressed: _openSos,
                      child: Text(s.openSos),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  if (!configured) _SetupCard(s: s),
                  if (chat.messages.isEmpty && configured)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(child: Text(s.emptyChat)),
                    ),
                  for (final m in chat.messages) _Bubble(message: m),
                  if (chat.notConfigured && !configured)
                    _Bubble(message: ChatMessage('assistant', s.notConfigured)),
                  if (chat.loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: 8),
                        Text(s.thinking),
                      ]),
                    ),
                  if (chat.error)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.errorMessage,
                              style: TextStyle(color: scheme.error)),
                          TextButton(
                            onPressed: () => ref
                                .read(chatControllerProvider.notifier)
                                .retry(),
                            child: Text(s.retry),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(hintText: s.inputHint),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: s.send,
                    onPressed: chat.loading ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final user = message.role == 'user';
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: user
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: user ? scheme.primaryContainer : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message.content),
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({required this.s});
  final DoctorAiStrings s;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.setupTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(s.setupBody),
            const SizedBox(height: 12),
            const AiSettingsSection(),
          ],
        ),
      ),
    );
  }
}
