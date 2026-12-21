import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/diagnostics/error_log.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'feedback_info.dart';

/// Opens a link outside the app; returns false when nothing can open it.
/// Overridden in tests.
final feedbackLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Shares a message with a file attached. Overridden in tests.
final feedbackSharerProvider =
    Provider<Future<void> Function(String subject, String text, String path)>(
      (ref) =>
          (subject, text, path) => SharePlus.instance.share(
            ShareParams(
              subject: subject,
              text: text,
              files: [XFile(path, mimeType: 'text/plain')],
            ),
          ),
    );

/// Email address in use; a provider so tests can turn the Email option on.
final feedbackEmailProvider = Provider<String>((ref) => feedbackEmail);

class FeedbackPage extends ConsumerStatefulWidget {
  const FeedbackPage({super.key});

  @override
  ConsumerState<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends ConsumerState<FeedbackPage> {
  bool _attachLog = false;

  Future<void> _open(Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.feedbackOpenFailed;
    var ok = false;
    try {
      ok = await ref.read(feedbackLauncherProvider)(uri);
    } catch (_) {}
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  Future<void> _email(FeedbackInfo info, String to) async {
    final s = context.l10n;
    if (!_attachLog) return _open(info.mailto(to, s.feedbackBodyPrompt));
    final messenger = ScaffoldMessenger.of(context);
    final file = await ref.read(errorLogProvider).readyFile();
    if (file == null) {
      messenger.showSnackBar(SnackBar(content: Text(s.feedbackNoLog)));
      return;
    }
    await ref.read(feedbackSharerProvider)(
      info.subject(),
      '${s.feedbackSendTo(to)}\n\n${info.body(s.feedbackBodyPrompt)}',
      file.path,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final info = ref.watch(feedbackInfoProvider(locale)).value;
    final to = ref.watch(feedbackEmailProvider).trim();

    return KitPage(
      title: s.feedbackTitle,
      child: KitList(
        children: [
          Text(
            s.feedbackIntro,
            style: MuiedType.body.copyWith(color: c.ink, height: 1.6),
          ),
          const SizedBox(height: Space.l),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Space.xs,
              bottom: Space.s,
            ),
            child: Text(
              s.feedbackWhatWeSend,
              style: MuiedType.label.copyWith(
                color: c.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(Radii.section),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The details stay in English and left-to-right so the
                  // user sees exactly the text that is sent.
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      info?.details ?? s.feedbackLoading,
                      key: const Key('feedbackDetails'),
                      style: MuiedType.label.copyWith(
                        color: c.ink,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  Text(
                    s.feedbackNoHealthData,
                    style: MuiedType.caption.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.x3),
          if (to.isNotEmpty) ...[
            KitPrimaryButton(
              key: const Key('feedbackEmail'),
              label: s.feedbackEmail,
              icon: Icons.mail_outline,
              onPressed: info == null ? null : () => _email(info, to),
            ),
            // Own Material so the tile's ink shows on the page background.
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const Key('feedbackAttachLog'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _attachLog,
                onChanged: (v) => setState(() => _attachLog = v ?? false),
                title: Text(
                  s.feedbackAttachLog,
                  style: MuiedType.label.copyWith(color: c.ink),
                ),
                subtitle: Text(
                  s.feedbackAttachLogHint,
                  style: MuiedType.caption.copyWith(color: c.inkMuted),
                ),
              ),
            ),
            const SizedBox(height: Space.l),
          ],
          KitSecondaryButton(
            key: const Key('feedbackGithub'),
            label: s.feedbackGithubIssue,
            onPressed: info == null
                ? null
                : () => _open(info.githubIssue(s.feedbackBodyPrompt)),
          ),
          const SizedBox(height: Space.s),
          Text(
            s.feedbackGithubHint,
            style: MuiedType.caption.copyWith(color: c.inkMuted),
          ),
        ],
      ),
    );
  }
}
