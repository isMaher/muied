import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../more/more_kit.dart';

/// Step-by-step: add medical info to the phone's own lock screen
/// (Android Medical information, iPhone Medical ID).
class PhoneMedicalInfoPage extends StatelessWidget {
  const PhoneMedicalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    return KitPage(
      title: s.emergencyCardStepsTitle,
      child: KitList(
        children: [
          Text(
            s.emergencyCardStepsIntro,
            style: MuiedType.body.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.xl),
          _Steps(
            title: s.emergencyCardAndroid,
            steps: [
              s.emergencyCardAndroidStep1,
              s.emergencyCardAndroidStep2,
              s.emergencyCardAndroidStep3,
              s.emergencyCardAndroidStep4,
              s.emergencyCardAndroidStep5,
            ],
          ),
          _Steps(
            title: s.emergencyCardIphone,
            steps: [
              s.emergencyCardIosStep1,
              s.emergencyCardIosStep2,
              s.emergencyCardIosStep3,
              s.emergencyCardIosStep4,
            ],
          ),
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
              horizontal: Space.l,
              vertical: Space.m,
            ),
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
                    style: MuiedType.label.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(
                    steps[i],
                    style: MuiedType.body.copyWith(color: c.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
