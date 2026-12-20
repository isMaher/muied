import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

const appVersion = '1.0.0';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.moreAbout)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: [
          Text(l.appName, style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(l.aboutVersion(appVersion), style: text.bodyMedium),
          const SizedBox(height: 20),
          Text(l.aboutPurpose, style: text.bodyLarge),
          const SizedBox(height: 16),
          Text(l.aboutPrivacy, style: text.bodyLarge),
          const SizedBox(height: 24),
          Text(l.aboutCredit, style: text.bodyMedium),
        ],
      ),
    );
  }
}
