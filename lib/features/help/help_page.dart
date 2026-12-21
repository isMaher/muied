import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import '../../l10n/l10n.dart';

/// One question and its answer.
typedef Faq = ({String q, String a});

/// Help / FAQ (M-42): eight short answers in Arabic and English.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final first = (q: s.helpRemindersQ, a: s.helpRemindersA);
    final rest = <Faq>[
      (q: s.helpDataQ, a: s.helpDataA),
      (q: s.helpBackupQ, a: s.helpBackupA),
      (q: s.helpAiQ, a: s.helpAiA),
      (q: s.helpEmergencyQ, a: s.helpEmergencyA),
      (q: s.helpLockQ, a: s.helpLockA),
      (q: s.helpDeleteQ, a: s.helpDeleteA),
      (q: s.helpShareQ, a: s.helpShareA),
    ];
    return KitPage(
      title: s.helpTitle,
      child: KitList(
        children: [
          KitGroup(
            children: [
              _FaqTile(
                faq: first,
                extra: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: KitSecondaryButton(
                    key: const Key('helpOpenCheck'),
                    label: s.helpOpenCheck,
                    onPressed: () => context.push('/more/reminder-check'),
                  ),
                ),
              ),
              for (final f in rest) _FaqTile(faq: f),
            ],
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.faq, this.extra});
  final Faq faq;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: c.primary,
      collapsedIconColor: c.inkMuted,
      tilePadding: const EdgeInsetsDirectional.symmetric(horizontal: Space.l),
      childrenPadding: const EdgeInsetsDirectional.fromSTEB(
        Space.l,
        0,
        Space.l,
        Space.l,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(
        faq.q,
        style: MuiedType.body.copyWith(
          fontWeight: FontWeight.w600,
          color: c.ink,
        ),
      ),
      children: [
        Text(faq.a, style: MuiedType.body.copyWith(color: c.ink, height: 1.6)),
        if (extra != null) ...[const SizedBox(height: Space.m), extra!],
      ],
    );
  }
}
