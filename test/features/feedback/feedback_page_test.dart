import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/diagnostics/error_log.dart';
import 'package:mouid/features/feedback/feedback_info.dart';
import 'package:mouid/features/feedback/feedback_page.dart';
import 'package:mouid/features/feedback/star_prompt.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

class _FakeLog extends ErrorLog {
  _FakeLog(this.path) : super(() async => Directory.systemTemp);
  final String? path;
  @override
  Future<File?> readyFile() async => path == null ? null : File(path!);
}

const _info = FeedbackInfo(
  appVersion: '1.0.0',
  os: 'Android',
  osVersion: '15 (SDK 35)',
  device: 'Google Pixel 8',
  locale: 'en',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  List<Uri> launched = [];
  List<String> shared = [];

  Future<void> pump(
    WidgetTester tester, {
    String email = '',
    String lang = 'en',
    String? log,
  }) async {
    launched = [];
    shared = [];
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(
      tester,
      const FeedbackPage(),
      db: db,
      lang: lang,
      overrides: [
        feedbackInfoProvider.overrideWith((ref, locale) async => _info),
        feedbackEmailProvider.overrideWithValue(email),
        feedbackLauncherProvider.overrideWithValue((uri) async {
          launched.add(uri);
          return true;
        }),
        feedbackSharerProvider.overrideWithValue((subject, text, path) async {
          shared.add('$subject|$path|$text');
        }),
        errorLogProvider.overrideWithValue(_FakeLog(log)),
      ],
    );
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await settle(tester);
  }

  testUi('shows exactly what is sent; email hidden without an address', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(_info.details), findsOneWidget);
    expect(find.byKey(const Key('feedbackEmail')), findsNothing);
    expect(find.byKey(const Key('feedbackAttachLog')), findsNothing);
    await tap(tester, 'feedbackGithub');
    expect(launched.single.host, 'github.com');
    expect(launched.single.queryParameters['body'], contains(_info.details));
  });

  testUi('email opens a prefilled mailto', (tester) async {
    await pump(tester, email: 'team@example.com');
    await tap(tester, 'feedbackEmail');
    expect(launched.single.scheme, 'mailto');
    expect(launched.single.path, 'team@example.com');
  });

  testUi('attach log shares the log file instead of mailto', (tester) async {
    await pump(tester, email: 'team@example.com', log: '/x/muied-errors.log');
    await tap(tester, 'feedbackAttachLog');
    await tap(tester, 'feedbackEmail');
    expect(launched, isEmpty);
    expect(shared.single, contains('/x/muied-errors.log'));
    expect(shared.single, contains('Send to: team@example.com'));
  });

  testUi('renders in ar without overflow', (tester) async {
    await pump(tester, email: 'team@example.com', lang: 'ar');
    expect(find.text('أرسل ملاحظاتك'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('More has a Send feedback row', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const MorePage(), db: db);
    await tester.scrollUntilVisible(
      find.byKey(const Key('moreFeedback')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(MorePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tap(tester, 'moreFeedback');
    expect(find.text('at /more/feedback'), findsOneWidget);
  });

  group('star prompt', () {
    Future<StarPrompt> host(WidgetTester tester) async {
      late StarPrompt prompt;
      final db = memoryDb();
      addTearDown(db.close);
      await pumpL10nPage(
        tester,
        Consumer(
          builder: (context, ref, _) {
            prompt = ref.read(starPromptProvider);
            return const Scaffold(body: SizedBox());
          },
        ),
        db: db,
        overrides: [
          feedbackLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
        ],
      );
      return prompt;
    }

    BuildContext ctx(WidgetTester tester) =>
        tester.element(find.byType(Scaffold).first);

    testUi('shows once on the 7th dose and opens the repo', (tester) async {
      launched = [];
      final prompt = await host(tester);
      final t = DateTime(2026, 12, 1, 9);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () =>
              prompt.moment(ctx(tester), StarMoment.doseTaken, t, scheduled: t),
        );
      }
      await settle(tester);
      expect(find.byKey(const Key('starPrompt')), findsNothing);
      // Not awaited: the future ends when the sheet closes.
      prompt.moment(ctx(tester), StarMoment.doseTaken, t, scheduled: t);
      await settle(tester);
      // Let the sheet finish sliding in.
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('starPrompt')), findsOneWidget);
      await tap(tester, 'starPromptStar');
      await tester.pump(const Duration(seconds: 1));
      expect(launched.single.toString(), repoUrl);
      expect(find.byKey(const Key('starPrompt')), findsNothing);

      final saved = await tester.runAsync(() => StarPromptStore().load());
      expect(saved!.shown, isTrue);
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () =>
              prompt.moment(ctx(tester), StarMoment.doseTaken, t, scheduled: t),
        );
      }
      await settle(tester);
      expect(find.byKey(const Key('starPrompt')), findsNothing);
    });

    testUi('SOS quiet period blocks the prompt', (tester) async {
      final prompt = await host(tester);
      final t = DateTime(2026, 12, 1, 9);
      await tester.runAsync(() => prompt.quiet(t));
      for (var i = 0; i < 7; i++) {
        await tester.runAsync(
          () =>
              prompt.moment(ctx(tester), StarMoment.doseTaken, t, scheduled: t),
        );
      }
      await settle(tester);
      expect(find.byKey(const Key('starPrompt')), findsNothing);
    });
  });
}
