import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'help_strings.dart';

/// Help / FAQ (M-42): eight short answers in Arabic and English.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = HelpStrings.of(context);
    final first = s.reminders;
    return KitPage(
      title: s.title,
      child: KitList(
        children: [
          KitGroup(children: [
            _FaqTile(
              faq: first,
              extra: Align(
                alignment: AlignmentDirectional.centerStart,
                child: KitSecondaryButton(
                  key: const Key('helpOpenCheck'),
                  label: s.openCheck,
                  onPressed: () => context.push('/more/reminder-check'),
                ),
              ),
            ),
            for (final f in s.rest) _FaqTile(faq: f),
          ]),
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
      tilePadding:
          const EdgeInsetsDirectional.symmetric(horizontal: Space.l),
      childrenPadding: const EdgeInsetsDirectional.fromSTEB(
          Space.l, 0, Space.l, Space.l),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(faq.q,
          style: MuiedType.body
              .copyWith(fontWeight: FontWeight.w600, color: c.ink)),
      children: [
        Text(faq.a,
            style: MuiedType.body.copyWith(color: c.ink, height: 1.6)),
        if (extra != null) ...[
          const SizedBox(height: Space.m),
          extra!,
        ],
      ],
    );
  }
}
