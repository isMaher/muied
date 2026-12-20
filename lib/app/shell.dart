import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n.dart';
import '../ui/bottom_nav.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: MuiedBottomNav(
        currentIndex: navigationShell.currentIndex,
        onSelected: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        destinations: [
          MuiedNavDestination(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            label: l.tabHome,
          ),
          MuiedNavDestination(
            icon: Icons.folder_outlined,
            selectedIcon: Icons.folder_rounded,
            label: l.tabRecords,
          ),
          MuiedNavDestination(
            icon: Icons.alarm_outlined,
            selectedIcon: Icons.alarm_rounded,
            label: l.tabReminders,
          ),
          MuiedNavDestination(
            icon: Icons.chat_bubble_outline_rounded,
            selectedIcon: Icons.chat_bubble_rounded,
            label: l.tabDoctor,
          ),
          MuiedNavDestination(
            icon: Icons.more_horiz_rounded,
            label: l.tabMore,
          ),
        ],
      ),
    );
  }
}
