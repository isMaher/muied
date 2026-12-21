import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/platform/uri_launcher.dart';
import '../../core/time/now.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import 'ai_client.dart';
import 'ai_config.dart';
import 'ai_consent.dart';
import 'ai_consent_sheet.dart';
import 'ai_settings_section.dart';
import 'chat_controller.dart';
import 'doctor_ai_text.dart';
import 'emergency_detector.dart';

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
  final _times = Expando<DateTime>('messageTime');

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _asking = false;

  Future<void> _send([String? preset]) async {
    final text = preset ?? _input.text;
    if (text.trim().isEmpty || _asking) return;
    final cfg = ref.read(aiConfigProvider);
    if (cfg.isConfigured && needsAiConsent(cfg.endpoint)) {
      final given = await ref.read(aiConsentProvider.notifier).current();
      if (!mounted) return;
      if (given == null) {
        _asking = true;
        final ok = await showAiConsentSheet(context, ref, cfg.endpoint);
        _asking = false;
        if (!ok || !mounted) return;
      }
    }
    if (preset == null) _input.clear();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    ref.read(chatControllerProvider.notifier).send(text, arabic: arabic);
  }

  void _announce(AppLocalizations s, ChatState chat) {
    final String text;
    if (chat.error) {
      text = s.doctorAiErrorFor(chat.errorDetail);
    } else if (chat.messages.isEmpty ||
        chat.messages.last.role != 'assistant') {
      return;
    } else if (chat.messages.last.stopped) {
      text = '${chat.messages.last.content}\n${s.doctorAiStopped}';
    } else {
      text = chat.messages.last.content;
    }
    SemanticsService.sendAnnouncement(
      View.of(context),
      text,
      Directionality.of(context),
    );
  }

  void _openSos() {
    final cb = widget.onOpenSos;
    if (cb != null) {
      cb();
    } else {
      context.go('/more/sos');
    }
  }

  Future<void> _call997() async {
    var ok = false;
    try {
      ok = await ref.read(uriLauncherProvider)(Uri(scheme: 'tel', path: '997'));
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.doctorAiCallFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final cfg = ref.watch(aiConfigProvider);
    final chat = ref.watch(chatControllerProvider);
    final configured = cfg.isConfigured;
    final now = ref.read(clockProvider)();
    for (final m in chat.messages) {
      _times[m] ??= now;
    }

    ref.listen(chatControllerProvider, (prev, next) {
      if (prev != null && prev.loading && !next.loading) _announce(s, next);
      final streaming = next.loading && next.draft.isNotEmpty;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        final end = _scroll.position.maxScrollExtent;
        if (streaming || MediaQuery.disableAnimationsOf(context)) {
          // Follow the growing answer without stacking animations.
          _scroll.jumpTo(end);
        } else {
          _scroll.animateTo(end, duration: Motion.fast, curve: Motion.curve);
        }
      });
    });

    final showStarters = configured && chat.messages.isEmpty && !chat.loading;

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          _Header(
            s: s,
            onClear: chat.messages.isNotEmpty
                ? () => ref.read(chatControllerProvider.notifier).clear()
                : null,
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.l,
                Space.l,
                Space.l,
                Space.l,
              ),
              children: [
                if (!configured) _SetupGuide(s: s),
                if (showStarters) _Starters(s: s, onPick: (t) => _send(t)),
                for (final m in chat.messages)
                  _Bubble(message: m, time: _times[m] ?? now, s: s),
                if (chat.notConfigured && !configured)
                  _Bubble(
                    message: ChatMessage('assistant', s.doctorAiNotConfigured),
                    time: now,
                    s: s,
                  ),
                if (chat.loading && chat.draft.isEmpty) const _Typing(),
                if (chat.loading && chat.draft.isNotEmpty)
                  // Screen readers hear the answer once, when it is complete.
                  Semantics(
                    label: s.doctorAiAnswering,
                    liveRegion: false,
                    excludeSemantics: true,
                    child: _Bubble(
                      message: ChatMessage('assistant', chat.draft),
                      time: now,
                      s: s,
                    ),
                  ),
                if (chat.error)
                  _ErrorBubble(
                    s: s,
                    detail: chat.errorDetail,
                    onRetry: () =>
                        ref.read(chatControllerProvider.notifier).retry(),
                  ),
              ],
            ),
          ),
          if (chat.emergency != EmergencyKind.none)
            _SosBanner(
              s: s,
              selfHarm: chat.emergency == EmergencyKind.selfHarm,
              onCall: _call997,
              onOpen: _openSos,
            ),
          _Composer(
            controller: _input,
            hint: s.doctorAiInputHint,
            tooltip: s.doctorAiSend,
            stopTooltip: s.doctorAiStop,
            busy: chat.loading,
            onSend: () => _send(),
            onStop: () => ref.read(chatControllerProvider.notifier).stop(),
          ),
        ],
      ),
    );
  }
}

Color _headerColor(BuildContext context) {
  final c = MuiedColors.of(context);
  return Theme.of(context).brightness == Brightness.dark
      ? c.primaryDeep
      : c.primary;
}

class _Header extends StatelessWidget {
  const _Header({required this.s, required this.onClear});
  final AppLocalizations s;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const onHeader = Colors.white;
    return Container(
      width: double.infinity,
      color: _headerColor(context),
      padding: EdgeInsetsDirectional.fromSTEB(
        Space.screen,
        top + Space.m,
        Space.s,
        Space.m,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    s.doctorAiHeaderTitle,
                    style: MuiedType.title.copyWith(color: onHeader),
                  ),
                ),
                if (s.doctorAiHeaderSubtitle case final sub?)
                  Text(
                    sub,
                    textDirection: TextDirection.ltr,
                    style: MuiedType.label.copyWith(
                      color: onHeader,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: Space.xs),
                Text(
                  s.doctorAiDisclaimer,
                  style: MuiedType.caption.copyWith(
                    color: onHeader.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          if (onClear != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: onHeader,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                textStyle: MuiedType.label.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onClear,
              child: Text(s.doctorAiClearChat),
            ),
        ],
      ),
    );
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.time, required this.s});
  final ChatMessage message;
  final DateTime time;
  final AppLocalizations s;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final user = message.role == 'user';
    final bg = user ? _headerColor(context) : c.surfaceMuted;
    final fg = user ? Colors.white : c.ink;
    const big = Radius.circular(20), small = Radius.circular(6);
    return Align(
      alignment: user
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: Space.xs),
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.l,
          Space.m,
          Space.l,
          Space.s,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadiusDirectional.only(
            topStart: big,
            topEnd: big,
            bottomStart: user ? big : small,
            bottomEnd: user ? small : big,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              message.content,
              style: MuiedType.body.copyWith(color: fg),
            ),
            const SizedBox(height: Space.xs),
            Text(
              message.stopped
                  ? '${_hhmm(time)} · ${s.doctorAiStopped}'
                  : _hhmm(time),
              style: MuiedType.caption.copyWith(
                color: fg.withValues(alpha: user ? 0.7 : 0.55),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Typing extends StatefulWidget {
  const _Typing();

  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && _started) {
      _ctl.stop();
      _started = false;
    } else if (!reduce && !_started) {
      _ctl.repeat();
      _started = true;
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final s = context.l10n;
    return Semantics(
      label: s.doctorAiThinking,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: Space.xs),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.l,
            vertical: Space.l,
          ),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AnimatedBuilder(
            animation: _ctl,
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: i < 2 ? Space.xs + 2 : 0,
                    ),
                    child: Opacity(
                      opacity: _started
                          ? 0.25 + 0.75 * _wave((_ctl.value - i * 0.18) % 1)
                          : 0.6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: c.inkMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _wave(double t) => t < 0.5 ? t * 2 : (1 - t) * 2;
}

class _ErrorBubble extends StatelessWidget {
  const _ErrorBubble({required this.s, required this.onRetry, this.detail});
  final AppLocalizations s;
  final String? detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: Space.xs),
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.l,
          Space.m,
          Space.l,
          Space.xs,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        decoration: BoxDecoration(
          color: c.dangerSoft,
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(20),
            topEnd: Radius.circular(20),
            bottomStart: Radius.circular(6),
            bottomEnd: Radius.circular(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.doctorAiErrorFor(detail),
              style: MuiedType.body.copyWith(color: c.danger),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: c.danger,
                minimumSize: const Size(0, 36),
                padding: EdgeInsets.zero,
                textStyle: MuiedType.label.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onRetry,
              child: Text(s.doctorAiRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _Starters extends StatelessWidget {
  const _Starters({required this.s, required this.onPick});
  final AppLocalizations s;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Space.xl),
        Semantics(
          header: true,
          child: Text(
            s.doctorAiStarterTitle,
            style: MuiedType.headline.copyWith(color: c.ink),
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          s.doctorAiEmptyChat,
          style: MuiedType.body.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: Space.l),
        for (final t in s.doctorAiStarters)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Material(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(Radii.control),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.control),
                onTap: () => onPick(t),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.l,
                    vertical: Space.m + 2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          t,
                          style: MuiedType.label.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: c.inkMuted,
                        textDirection: null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SosBanner extends StatelessWidget {
  const _SosBanner({
    required this.s,
    required this.selfHarm,
    required this.onCall,
    required this.onOpen,
  });
  final AppLocalizations s;

  /// Calmer, supportive wording for self-harm or suicide phrases.
  final bool selfHarm;
  final VoidCallback onCall, onOpen;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsetsDirectional.fromSTEB(
        Space.m,
        Space.s,
        Space.m,
        0,
      ),
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        color: c.dangerSoft,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: c.danger.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            selfHarm ? s.doctorAiSelfHarmBanner : s.doctorAiSosBanner,
            style: MuiedType.label.copyWith(
              color: c.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.danger,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: Space.l),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.control),
                  ),
                  textStyle: MuiedType.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: onCall,
                child: Text(s.doctorAiCall997),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: c.danger,
                  minimumSize: const Size(0, 40),
                  textStyle: MuiedType.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: onOpen,
                child: Text(s.doctorAiOpenSos),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.hint,
    required this.tooltip,
    required this.stopTooltip,
    required this.busy,
    required this.onSend,
    required this.onStop,
  });
  final TextEditingController controller;
  final String hint, tooltip, stopTooltip;
  final bool busy;
  final VoidCallback onSend, onStop;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.line)),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        Space.m,
        Space.s,
        Space.m,
        Space.s + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              style: MuiedType.body.copyWith(color: c.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: MuiedType.body.copyWith(color: c.inkMuted),
                filled: true,
                fillColor: c.surfaceMuted,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.l,
                  vertical: Space.m,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.section),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.section),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.section),
                  borderSide: BorderSide(color: c.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, _) {
              final enabled = busy || v.text.trim().isNotEmpty;
              return IconButton(
                tooltip: busy ? stopTooltip : tooltip,
                onPressed: enabled ? (busy ? onStop : onSend) : null,
                style: IconButton.styleFrom(
                  backgroundColor: _headerColor(context),
                  disabledBackgroundColor: c.surfaceMuted,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: c.inkMuted.withValues(alpha: 0.6),
                  fixedSize: const Size(44, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.control),
                  ),
                ),
                icon: Icon(
                  busy ? Icons.stop_rounded : Icons.send_rounded,
                  size: 20,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SetupGuide extends StatelessWidget {
  const _SetupGuide({required this.s});
  final AppLocalizations s;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final steps = [
      s.doctorAiSetupStep1,
      s.doctorAiSetupStep2,
      s.doctorAiSetupStep3,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.doctorAiSetupTitle,
              style: MuiedType.headline.copyWith(color: c.ink),
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            s.doctorAiSetupSubtitle,
            style: MuiedType.body.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.l),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: MuiedType.number.copyWith(
                        fontSize: 14,
                        color: c.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        steps[i],
                        style: MuiedType.body.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.s),
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: c.inkMuted),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text(
                    s.doctorAiPrivacyLine,
                    style: MuiedType.label.copyWith(color: c.inkMuted),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(Space.l),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Radii.section),
              border: Border.all(color: c.line),
            ),
            child: const AiSettingsSection(),
          ),
        ],
      ),
    );
  }
}
