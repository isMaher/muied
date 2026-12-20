import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/settings.dart';
import '../../l10n/l10n.dart';
import '../profile/profile_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  bool _adult = false;
  bool _terms = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(24),
          children: [
            const SizedBox(height: 32),
            Icon(Icons.health_and_safety_outlined,
                size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(l.appName,
                style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(l.welcomeTagline, style: text.bodyLarge),
            const SizedBox(height: 32),
            CheckboxListTile(
              key: const Key('ageCheckbox'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _adult,
              onChanged: (v) => setState(() => _adult = v ?? false),
              title: Text(l.ageConfirm),
            ),
            CheckboxListTile(
              key: const Key('termsCheckbox'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _terms,
              onChanged: (v) => setState(() => _terms = v ?? false),
              title: Text(l.termsConfirm),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('continueButton'),
              onPressed: _adult && _terms
                  ? () => context.go('/onboarding/profile')
                  : null,
              child: Text(l.continueLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Profile setup step of onboarding; saving or skipping finishes onboarding.
class ProfileSetupPage extends ConsumerWidget {
  const ProfileSetupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Future<void> finish() async {
      await ref.read(settingsProvider.notifier).completeOnboarding();
      if (context.mounted) context.go('/home');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.profileSetupTitle),
        actions: [
          TextButton(
            key: const Key('skipButton'),
            onPressed: finish,
            child: Text(l.skip),
          ),
        ],
      ),
      body: ProfileForm(hint: l.profileSetupHint, onSaved: finish),
    );
  }
}
