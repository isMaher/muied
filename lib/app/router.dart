import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/more/about_page.dart';
import '../features/more/more_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../features/doctor_ai/doctor_ai_page.dart';
import '../features/help/help_page.dart';
import '../features/feedback/feedback_page.dart';
import '../features/feedback/star_prompt.dart' show watchQuietMoments;
import '../features/reminder_health/reminder_health_page.dart';
import '../features/settings/settings_page.dart';
import '../features/home/home_page.dart';
import '../features/records/records_routes.dart';
import '../features/reminders/reminders_routes.dart';
import '../features/share/share_page.dart';
import '../features/sos/sos_page.dart';
import '../features/emergency_card/emergency_card_page.dart';
import '../features/emergency_card/phone_medical_info_page.dart';
import '../features/history/history_page.dart';
import '../ui/gallery_page.dart';
import 'settings.dart';
import 'shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

// Each feature owns its own block below. Sub-routes use parentNavigatorKey:
// rootNavigatorKey so they open full screen above the bottom bar. A task
// replaces only the lines of its own block.
//
// Placeholder helper for routes whose real page lands in a later task.

// ---- home route (task 6) ----
Widget _homeBuilder(BuildContext c, GoRouterState s) => const HomePage();

// ---- records routes (task 3) ----
Widget _recordsBuilder(BuildContext c, GoRouterState s) => const RecordsPage();
final _recordsSubRoutes = <RouteBase>[
  for (final r in recordsSubRoutes())
    GoRoute(
      path: r.path,
      parentNavigatorKey: rootNavigatorKey,
      builder: r.builder,
      routes: [
        for (final c in r.routes.cast<GoRoute>())
          GoRoute(
            path: c.path,
            parentNavigatorKey: rootNavigatorKey,
            builder: c.builder,
          ),
      ],
    ),
];

// ---- reminders routes (task 4) ----
Widget _remindersBuilder(BuildContext c, GoRouterState s) =>
    const RemindersPage();
final _remindersSubRoutes = <RouteBase>[
  for (final r in remindersSubRoutes())
    GoRoute(
      path: r.path,
      parentNavigatorKey: rootNavigatorKey,
      builder: r.builder,
    ),
];

// ---- doctor route (task 5) ----
Widget _doctorBuilder(BuildContext c, GoRouterState s) => const DoctorAiPage();

// ---- more routes owned by task 6: sos, share, settings ----
Widget _sosBuilder(BuildContext c, GoRouterState s) => const SosPage();
Widget _shareBuilder(BuildContext c, GoRouterState s) => const SharePage();
Widget _settingsBuilder(BuildContext c, GoRouterState s) =>
    const SettingsPage();

// ---- more routes owned by task 2 (do not edit): profile, about ----
Widget _profileBuilder(BuildContext c, GoRouterState s) => const ProfilePage();
Widget _aboutBuilder(BuildContext c, GoRouterState s) => const AboutPage();

// ---- history route (M-38) ----
Widget _historyBuilder(BuildContext c, GoRouterState s) => const HistoryPage();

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
      // Design gallery, debug builds only.
      if (kDebugMode)
        GoRoute(path: '/dev/gallery', builder: (c, s) => const GalleryPage()),
      GoRoute(
        path: '/onboarding',
        builder: (c, s) => const OnboardingPage(),
        routes: [
          GoRoute(path: 'profile', builder: (c, s) => const ProfileSetupPage()),
          GoRoute(
            path: 'medicine',
            builder: (c, s) => const FirstMedicinePage(),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: _homeBuilder)],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                builder: _recordsBuilder,
                routes: _recordsSubRoutes,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reminders',
                builder: _remindersBuilder,
                routes: _remindersSubRoutes,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/doctor', builder: _doctorBuilder)],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (c, s) => const MorePage(),
                routes: [
                  GoRoute(
                    path: 'profile',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: _profileBuilder,
                  ),
                  GoRoute(
                    path: 'sos',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: _sosBuilder,
                  ),
                  GoRoute(
                    path: 'share',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: _shareBuilder,
                  ),
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: _settingsBuilder,
                  ),
                  GoRoute(
                    path: 'about',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: _aboutBuilder,
                  ),
                  GoRoute(
                    path: 'reminder-check',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (c, s) => const ReminderHealthPage(),
                  ),
                  GoRoute(
                    path: 'help',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (c, s) => const HelpPage(),
                  ),
                  GoRoute(
                    path: 'emergency-card',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (c, s) => const EmergencyCardPage(),
                    routes: [
                      GoRoute(
                        path: 'phone-steps',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (c, s) => const PhoneMedicalInfoPage(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'feedback',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (c, s) => const FeedbackPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/history', builder: _historyBuilder),
    ],
  );
  ref.onDispose(router.dispose);
  watchQuietMoments(ref, router);
  return router;
});
