import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/settings.dart';
import '../../l10n/l10n.dart';
import '../../ui/buttons.dart';
import '../../ui/tokens.dart';
import '../profile/profile_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _steps = 3;
  int _step = 0;
  bool _adult = false;
  bool _terms = false;

  bool get _last => _step == _steps - 1;
  bool get _canContinue => !_last || (_adult && _terms);

  void _go() {
    if (_last) {
      context.go('/onboarding/profile');
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = MuiedColors.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);

    final (title, body, art) = switch (_step) {
      0 => (
        l.onboardingStep1Title,
        l.onboardingStep1Body,
        _OnboardingArt.records,
      ),
      1 => (
        l.onboardingStep2Title,
        l.onboardingStep2Body,
        _OnboardingArt.phone,
      ),
      _ => (
        l.onboardingStep3Title,
        l.onboardingStep3Body,
        _OnboardingArt.check,
      ),
    };

    return Scaffold(
      backgroundColor: c.primaryDeep,
      body: Column(
        children: [
          _OnboardingBand(art: art, appName: l.appName),
          Expanded(
            child: _OnboardingSheet(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.screen,
                    Space.xxl,
                    Space.screen,
                    Space.l,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: AnimatedSwitcher(
                            duration: reduce ? Duration.zero : Motion.fast,
                            switchInCurve: Motion.curve,
                            child: Column(
                              key: ValueKey(_step),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: MuiedType.title.copyWith(
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: Space.s),
                                Text(
                                  body,
                                  style: MuiedType.body.copyWith(
                                    color: c.inkMuted,
                                  ),
                                ),
                                if (_last) ...[
                                  const SizedBox(height: Space.xl),
                                  _CheckRow(
                                    key: const Key('ageCheckbox'),
                                    label: l.ageConfirm,
                                    value: _adult,
                                    onChanged: (v) =>
                                        setState(() => _adult = v),
                                  ),
                                  const SizedBox(height: Space.s),
                                  _CheckRow(
                                    key: const Key('termsCheckbox'),
                                    label: l.termsConfirm,
                                    value: _terms,
                                    onChanged: (v) =>
                                        setState(() => _terms = v),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.l),
                      Row(
                        children: [
                          Semantics(
                            label: l.onboardingProgress(_step + 1, _steps),
                            child: _ProgressDots(count: _steps, index: _step),
                          ),
                          const Spacer(),
                          if (_step > 0)
                            Semantics(
                              container: true,
                              button: true,
                              child: GestureDetector(
                                onTap: () => setState(() => _step--),
                                behavior: HitTestBehavior.opaque,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                    minWidth: 48,
                                  ),
                                  child: Center(
                                    child: Text(
                                      l.onboardingBack,
                                      style: MuiedType.label.copyWith(
                                        color: c.inkMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(width: Space.m),
                          _OnboardingButton(
                            key: const Key('continueButton'),
                            label: _last ? l.continueLabel : l.onboardingNext,
                            onPressed: _canContinue ? _go : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private visual pieces. Later swappable for shared lib/ui components.
// ---------------------------------------------------------------------------

enum _OnboardingArt { records, phone, check }

class _OnboardingBand extends StatelessWidget {
  const _OnboardingBand({required this.art, required this.appName});
  final _OnboardingArt art;
  final String appName;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      color: c.primaryDeep,
      width: double.infinity,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 220,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _BandLinesPainter())),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.screen,
                  Space.xl,
                  Space.screen,
                  Space.x3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: _MarkIcon(),
                        ),
                        const SizedBox(width: Space.m),
                        Text(
                          appName,
                          style: MuiedType.headline.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    AnimatedSwitcher(
                      duration: Motion.fast,
                      child: SizedBox(
                        key: ValueKey(art),
                        height: 88,
                        width: 88,
                        child: CustomPaint(painter: _ArtPainter(art)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BandLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final y = 36.0 + i * 34;
      final x = size.width * 0.5;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + size.width * (i == 4 ? 0.2 : 0.38), y),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_BandLinesPainter old) => false;
}

/// Document with two lines and a paperclip, white on the band.
class _MarkIcon extends StatelessWidget {
  const _MarkIcon();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ArtPainter(null));
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art);
  final _OnboardingArt? art;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (art) {
      case null:
      case _OnboardingArt.records:
        final doc = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, w * 0.08, w * 0.58, w * 0.84),
          Radius.circular(w * 0.1),
        );
        canvas.drawRRect(doc, stroke);
        canvas.drawLine(
          Offset(w * 0.32, w * 0.4),
          Offset(w * 0.62, w * 0.4),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.32, w * 0.56),
          Offset(w * 0.55, w * 0.56),
          stroke,
        );
        // paperclip
        final clip = Path()
          ..moveTo(w * 0.62, w * 0.02)
          ..lineTo(w * 0.62, w * 0.3)
          ..arcToPoint(
            Offset(w * 0.82, w * 0.3),
            radius: Radius.circular(w * 0.1),
          )
          ..lineTo(w * 0.82, w * 0.12);
        canvas.drawPath(clip, stroke..strokeWidth = w * 0.04);
      case _OnboardingArt.phone:
        final ph = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.26, w * 0.06, w * 0.48, w * 0.88),
          Radius.circular(w * 0.1),
        );
        canvas.drawRRect(ph, stroke);
        // lock
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.4, w * 0.48, w * 0.2, w * 0.17),
            Radius.circular(w * 0.03),
          ),
          stroke,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.43, w * 0.33, w * 0.14, w * 0.2),
          3.14159,
          3.14159,
          false,
          stroke,
        );
      case _OnboardingArt.check:
        canvas.drawCircle(Offset(w / 2, w / 2), w * 0.4, stroke);
        final tick = Path()
          ..moveTo(w * 0.34, w * 0.52)
          ..lineTo(w * 0.46, w * 0.64)
          ..lineTo(w * 0.68, w * 0.38);
        canvas.drawPath(tick, stroke);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}

class _OnboardingSheet extends StatelessWidget {
  const _OnboardingSheet({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.hero),
        ),
      ),
      child: child,
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.count, required this.index});
  final int count, index;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.curve,
            margin: const EdgeInsetsDirectional.only(end: Space.s),
            width: i == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? c.primary : c.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

class _OnboardingButton extends StatelessWidget {
  const _OnboardingButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final enabled = onPressed != null;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        // 48dp tap target around the 44dp button.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: Motion.fast,
              constraints: const BoxConstraints(minHeight: 44, minWidth: 120),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.xl,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: enabled ? c.primary : c.surfaceMuted,
                borderRadius: BorderRadius.circular(Radii.control),
              ),
              child: Text(
                label,
                style: MuiedType.label.copyWith(
                  fontWeight: FontWeight.w600,
                  color: enabled
                      ? (dark ? c.background : Colors.white)
                      : c.inkMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The label is read once, with the checked state.
    return Semantics(
      container: true,
      checked: value,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: Space.s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: Motion.fast,
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: value ? c.primary : Colors.transparent,
                  border: Border.all(color: value ? c.primary : c.inkMuted),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: value
                    ? Icon(
                        Icons.check,
                        size: 16,
                        color: dark ? c.background : Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(
                  label,
                  style: MuiedType.body.copyWith(color: c.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Profile setup step of onboarding. Saving or skipping finishes onboarding
/// and moves on to [FirstMedicinePage].
class ProfileSetupPage extends ConsumerWidget {
  const ProfileSetupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Future<void> finish() async {
      await ref.read(settingsProvider.notifier).completeOnboarding();
      if (context.mounted) context.go(FirstMedicinePage.path);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.profileSetupTitle),
        actions: [
          TextButton(
            key: const Key('skipButton'),
            // On the band, not in the primary color it would vanish into.
            style: TextButton.styleFrom(
              foregroundColor: MuiedColors.of(context).onBand,
            ),
            onPressed: finish,
            child: Text(l.skip),
          ),
        ],
      ),
      body: ProfileForm(hint: l.profileSetupHint, onSaved: finish),
    );
  }
}

/// Last onboarding step: offers to add the first medicine right away.
/// Onboarding is already complete here, so both actions leave onboarding.
class FirstMedicinePage extends StatelessWidget {
  const FirstMedicinePage({super.key});

  static const path = '/onboarding/medicine';
  static const medicineFormPath = '/reminders/medicine/new';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = MuiedColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.screen,
            Space.xxl,
            Space.screen,
            Space.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.medication_outlined,
                        size: 48,
                        color: c.primary,
                      ),
                      const SizedBox(height: Space.xl),
                      Semantics(
                        header: true,
                        child: Text(
                          l.onboardingFirstMedicineTitle,
                          style: MuiedType.title.copyWith(color: c.ink),
                        ),
                      ),
                      const SizedBox(height: Space.s),
                      Text(
                        l.onboardingFirstMedicineBody,
                        style: MuiedType.body.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.l),
              PrimaryButton(
                key: const Key('addFirstMedicineButton'),
                label: l.onboardingAddFirstMedicine,
                expand: true,
                onPressed: () => context.go(medicineFormPath),
              ),
              const SizedBox(height: Space.s),
              SecondaryButton(
                key: const Key('laterButton'),
                label: l.onboardingLater,
                expand: true,
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
