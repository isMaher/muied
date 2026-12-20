import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/more/about_page.dart';
import '../features/more/more_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../l10n/l10n.dart';
import 'placeholder_page.dart';
import 'settings.dart';
import 'shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

// Each feature owns its own block below. Sub-routes use parentNavigatorKey:
// rootNavigatorKey so they open full screen above the bottom bar. A task
// replaces only the lines of its own block.
//
// Placeholder helper for routes whose real page lands in a later task.
Widget _soon(BuildContext c, String title) => PlaceholderPage(title: title);

// ---- home route (task 6) ----
Widget _homeBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabHome);

// ---- records routes (task 3) ----
Widget _recordsBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabRecords);
Widget _recordNewBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabRecords);
Widget _recordDetailBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabRecords);
Widget _recordEditBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabRecords);
final _recordsSubRoutes = <RouteBase>[
  GoRoute(path: 'new', parentNavigatorKey: rootNavigatorKey, builder: _recordNewBuilder),
  GoRoute(path: ':id', parentNavigatorKey: rootNavigatorKey, builder: _recordDetailBuilder, routes: [
    GoRoute(path: 'edit', parentNavigatorKey: rootNavigatorKey, builder: _recordEditBuilder),
  ]),
];

// ---- reminders routes (task 4) ----
Widget _remindersBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabReminders);
Widget _medicineNewBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabReminders);
Widget _medicineEditBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabReminders);
Widget _appointmentNewBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabReminders);
Widget _appointmentEditBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabReminders);
final _remindersSubRoutes = <RouteBase>[
  GoRoute(path: 'medicine/new', parentNavigatorKey: rootNavigatorKey, builder: _medicineNewBuilder),
  GoRoute(path: 'medicine/:id', parentNavigatorKey: rootNavigatorKey, builder: _medicineEditBuilder),
  GoRoute(path: 'appointment/new', parentNavigatorKey: rootNavigatorKey, builder: _appointmentNewBuilder),
  GoRoute(path: 'appointment/:id', parentNavigatorKey: rootNavigatorKey, builder: _appointmentEditBuilder),
];

// ---- doctor route (task 5) ----
Widget _doctorBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.tabDoctor);

// ---- more routes owned by task 6: sos, share, settings ----
Widget _sosBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.moreSos);
Widget _shareBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.moreShare);
Widget _settingsBuilder(BuildContext c, GoRouterState s) =>
    _soon(c, c.l10n.moreSettings);

// ---- more routes owned by task 2 (do not edit): profile, about ----
Widget _profileBuilder(BuildContext c, GoRouterState s) => const ProfilePage();
Widget _aboutBuilder(BuildContext c, GoRouterState s) => const AboutPage();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(settingsProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final onboarded = ref.read(settingsProvider).value?.onboarded ?? true;
      final inOnboarding = state.matchedLocation.startsWith('/onboarding');
      if (!onboarded && !inOnboarding) return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (c, s) => const OnboardingPage(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (c, s) => const ProfileSetupPage(),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: _homeBuilder),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/records', builder: _recordsBuilder, routes: _recordsSubRoutes),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/reminders', builder: _remindersBuilder, routes: _remindersSubRoutes),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/doctor', builder: _doctorBuilder),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/more', builder: (c, s) => const MorePage(), routes: [
              GoRoute(path: 'profile', parentNavigatorKey: rootNavigatorKey, builder: _profileBuilder),
              GoRoute(path: 'sos', parentNavigatorKey: rootNavigatorKey, builder: _sosBuilder),
              GoRoute(path: 'share', parentNavigatorKey: rootNavigatorKey, builder: _shareBuilder),
              GoRoute(path: 'settings', parentNavigatorKey: rootNavigatorKey, builder: _settingsBuilder),
              GoRoute(path: 'about', parentNavigatorKey: rootNavigatorKey, builder: _aboutBuilder),
            ]),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
