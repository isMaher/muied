import 'package:flutter/material.dart';

import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'emergency_card_strings.dart';

/// Step-by-step: add medical info to the phone's own lock screen
/// (Android Medical information, iPhone Medical ID).
class PhoneMedicalInfoPage extends StatelessWidget {
  const PhoneMedicalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = EmergencyCardStrings.of(context);
    final c = MuiedColors.of(context);
    return KitPage(
      title: s.stepsTitle,
      child: KitList(
        children: [
          Text(s.stepsIntro, style: MuiedType.body.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.xl),
          _Steps(title: s.android, steps: s.androidSteps),
          _Steps(title: s.iphone, steps: s.iosSteps),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.title, required this.steps});
  final String title;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return KitGroup(
      title: title,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.l, vertical: Space.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: c.accentSoft, shape: BoxShape.circle),
                  child: Text('${i + 1}',
                      style: MuiedType.label.copyWith(
                          color: c.primary, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(steps[i],
                      style: MuiedType.body.copyWith(color: c.ink)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
