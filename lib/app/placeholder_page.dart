import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// Stand-in for screens owned by later tasks. Replace the route builder in
/// router.dart with the real page.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text(context.l10n.comingSoon)),
      );
}
