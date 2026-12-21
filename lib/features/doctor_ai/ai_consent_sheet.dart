import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/uri_launcher.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import 'ai_config.dart';
import 'ai_consent.dart';
import 'doctor_ai_text.dart';

/// Shows the consent sheet. Returns true and stores the date when the user
/// taps "I agree".
Future<bool> showAiConsentSheet(
  BuildContext context,
  WidgetRef ref,
  String endpoint,
) async {
  final agreed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AiConsentSheet(endpoint: endpoint),
  );
  if (agreed != true) return false;
  await ref.read(aiConsentProvider.notifier).agree();
  return true;
}

class AiConsentSheet extends ConsumerWidget {
  const AiConsentSheet({super.key, required this.endpoint});
  final String endpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final openRouter = isOpenRouter(endpoint);
    final points = [
      s.doctorAiConsentWhereFor(aiServiceName(endpoint), us: openRouter),
      if (openRouter) s.doctorAiConsentFreeModels,
      s.doctorAiConsentRecords,
      s.doctorAiConsentNoIds,
      s.doctorAiConsentNotDoctor,
    ];
    final btnShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.control),
    );
    final btnText = MuiedType.label.copyWith(fontWeight: FontWeight.w600);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.screen,
          0,
          Space.screen,
          Space.l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.doctorAiConsentTitle,
              style: MuiedType.headline.copyWith(color: c.ink),
            ),
            const SizedBox(height: Space.m),
            for (final p in points)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: c.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(
                        p,
                        style: MuiedType.body.copyWith(color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: c.primary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 40),
                textStyle: btnText,
              ),
              onPressed: () async {
                try {
                  await ref.read(uriLauncherProvider)(
                    Uri.parse(privacyPolicyUrl),
                  );
                } catch (_) {}
              },
              child: Text(s.doctorAiPrivacyPolicy),
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: btnShape,
                      side: BorderSide(color: c.line),
                      textStyle: btnText,
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(s.doctorAiNotNow),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: btnShape,
                      textStyle: btnText,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(s.doctorAiAgree),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
