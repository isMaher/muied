import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/time/now.dart';
import 'package:mouid/core/time/time_format.dart';

AppDatabase memoryDb() => AppDatabase.forTesting(NativeDatabase.memory());

final testNow = DateTime(2024, 6, 15, 12);

/// Pumps [page] in a tiny router so context.go/push work, at 360x690.
Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  required AppDatabase db,
  String lang = 'en',
  List<Override> overrides = const [],
}) async {
  useWesternDigits();
  tester.view.physicalSize = const Size(360, 690);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/:a',
        builder: (_, s) => Scaffold(body: Text('at ${s.uri}')),
      ),
      GoRoute(
        path: '/:a/:b',
        builder: (_, s) => Scaffold(body: Text('at ${s.uri}')),
      ),
      GoRoute(
        path: '/:a/:b/:c',
        builder: (_, s) => Scaffold(body: Text('at ${s.uri}')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => testNow),
        ...overrides,
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: Locale(lang),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ),
  );
  await settle(tester);
}

/// Streams from drift need real async time to emit.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();
  }
}

/// testWidgets that unmounts the tree at the end so drift's stream cleanup
/// timers run before the framework checks for pending timers. The unmount
/// runs even when the body fails, so a failure is reported instead of
/// hanging in teardown.
void testUi(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });
}
