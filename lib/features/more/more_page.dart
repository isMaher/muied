import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget tile(IconData icon, String label, String path) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(path),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.tabMore)),
      body: ListView(
        children: [
          tile(Icons.person_outline, l.moreProfile, '/more/profile'),
          tile(Icons.emergency_outlined, l.moreSos, '/more/sos'),
          tile(Icons.ios_share, l.moreShare, '/more/share'),
          tile(Icons.settings_outlined, l.moreSettings, '/more/settings'),
          tile(Icons.info_outline, l.moreAbout, '/more/about'),
        ],
      ),
    );
  }
}
