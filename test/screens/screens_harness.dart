import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mouid/app/theme.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/time/now.dart';
import 'package:mouid/core/time/time_format.dart';
import 'package:mouid/features/doctor_ai/ai_client.dart';
import 'package:mouid/features/doctor_ai/ai_config.dart';
import 'package:mouid/features/doctor_ai/doctor_ai_page.dart';
import 'package:mouid/features/help/help_page.dart';
import 'package:mouid/features/history/history_page.dart';
import 'package:mouid/features/home/home_page.dart';
import 'package:mouid/features/onboarding/onboarding_page.dart';
import 'package:mouid/features/reminder_health/reminder_health_page.dart';
import 'package:mouid/features/reminder_health/reminder_health_platform.dart';
import 'package:mouid/features/records/records_routes.dart';
import 'package:mouid/features/reminders/reminders_routes.dart';
import 'package:mouid/features/share/share_page.dart';
import 'package:mouid/features/sos/emergency_numbers.dart';
import 'package:mouid/features/sos/sos_page.dart';
import 'package:mouid/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screens covered by the text-scaling tests.
enum Screen {
  home,
  records,
  reminders,
  sos,
  doctorAi,
  share,
  history,
  help,
  reminderCheck,
  onboarding,
  firstMedicine,
}

/// The six main screens in the goldens (roadmap M-50, M-51).
const mainScreens = [
  Screen.home,
  Screen.records,
  Screen.reminders,
  Screen.sos,
  Screen.doctorAi,
  Screen.share,
];

/// Fixed clock: Saturday 15 June 2024, 12:00.
final screensNow = DateTime(2024, 6, 15, 12);

const screenSize = Size(360, 690);

/// Pumps [screen] with seeded fake data, the Muied theme and l10n, a fixed
/// clock and [textScale]. Returns the in-memory database; it is closed in
/// tear-down.
Future<AppDatabase> pumpScreen(
  WidgetTester tester,
  Screen screen, {
  String lang = 'en',
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) async {
  final db = await pumpPage(
    tester,
    switch (screen) {
      Screen.home => const HomePage(),
      Screen.records => const RecordsPage(),
      Screen.reminders => const RemindersPage(),
      Screen.sos => const SosPage(),
      Screen.doctorAi => DoctorAiPage(onOpenSos: () {}),
      Screen.share => const SharePage(),
      Screen.history => const HistoryPage(),
      Screen.help => const HelpPage(),
      Screen.reminderCheck => const ReminderHealthPage(),
      Screen.onboarding => const OnboardingPage(),
      Screen.firstMedicine => const FirstMedicinePage(),
    },
    lang: lang,
    brightness: brightness,
    textScale: textScale,
  );

  if (screen == Screen.doctorAi) {
    await tester.enterText(
      find.byType(TextField),
      lang == 'ar'
          ? 'عندي صداع منذ يومين'
          : 'I have had a headache for two days',
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await settleScreen(tester);
  }
  return db;
}

/// Pumps any [page] with the same seeded data, theme, l10n and clock as
/// [pumpScreen]. [overrides] are added to the harness overrides.
Future<AppDatabase> pumpPage(
  WidgetTester tester,
  Widget page, {
  String lang = 'en',
  Brightness brightness = Brightness.light,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  useWesternDigits();
  tester.view.physicalSize = screenSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.runAsync(() => _seed(db, lang));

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
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => screensNow),
        httpClientProvider.overrideWithValue(_aiClient(lang)),
        aiConfigProvider.overrideWith(_FixedAiConfig.new),
        reminderHealthPlatformProvider.overrideWithValue(_FakeHealth()),
        // Goldens show the Saudi numbers whatever the machine's region.
        deviceCountryProvider.overrideWithValue('SA'),
        ...overrides,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        theme: buildTheme(brightness),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await settleScreen(tester);
  return db;
}

/// Drift streams need real async time to emit.
Future<void> settleScreen(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Unmounts the tree at the end so drift's stream clean-up timers fire
/// before the framework checks for pending timers.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Scrolls every vertical scrollable on screen to its end, a page at a
/// time, so lazily built rows are laid out too.
Future<void> scrollThrough(WidgetTester tester) async {
  final scrollables = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  );
  final count = scrollables.evaluate().length;
  for (var i = 0; i < count; i++) {
    final f = scrollables.at(i);
    if (f.evaluate().isEmpty) continue;
    for (var step = 0; step < 15; step++) {
      final pos = tester.state<ScrollableState>(f).position;
      if (pos.pixels >= pos.maxScrollExtent) break;
      pos.jumpTo((pos.pixels + 300).clamp(0, pos.maxScrollExtent));
      await tester.pump();
    }
  }
}

class _FakeHealth implements ReminderHealthPlatform {
  @override
  Future<ReminderHealthSnapshot> check() async => ReminderHealthSnapshot(
    notifications: true,
    exactAlarms: false,
    battery: false,
    nextAlarm: DateTime(2024, 6, 15, 14),
    pendingCount: 6,
  );

  @override
  Future<void> open(SettingTarget target) async {}

  @override
  Future<void> sendTest({
    required String channelName,
    required String title,
    required String body,
    Duration delay = const Duration(seconds: 10),
  }) async {}
}

class _FixedAiConfig extends AiConfigNotifier {
  @override
  AiConfig build() => const AiConfig(endpoint: 'http://ai.test');
}

http.Client _aiClient(String lang) => MockClient(
  (r) async => http.Response(
    jsonEncode({
      'choices': [
        {
          'message': {
            'content': lang == 'ar'
                ? 'اشرب الماء وارتح في مكان هادئ. إذا استمر الصداع أكثر من ثلاثة أيام أو صاحبه تشوش في الرؤية فراجع الطبيب.'
                : 'Drink water and rest in a quiet room. If the headache lasts more than three days or comes with blurred vision, see a doctor.',
          },
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  ),
);

Future<void> _seed(AppDatabase db, String lang) async {
  final ar = lang == 'ar';
  await db
      .into(db.profiles)
      .insert(
        ProfilesCompanion.insert(
          name: Value(ar ? 'سلمى عبدالرحمن' : 'Salma Abdulrahman'),
          birthDate: Value(DateTime(1990, 3, 4)),
          sex: const Value(Sex.female),
          bloodType: const Value(BloodType.oPos),
          allergies: Value(
            ar ? 'البنسلين، الفول السوداني' : 'Penicillin, peanuts',
          ),
          chronicConditions: Value(
            ar ? 'السكري من النوع الثاني' : 'Type 2 diabetes',
          ),
          emergencyContactName: Value(
            ar ? 'أحمد عبدالرحمن' : 'Ahmed Abdulrahman',
          ),
          emergencyContactPhone: const Value('0500000000'),
        ),
      );
  final lab = await db
      .into(db.records)
      .insert(
        RecordsCompanion.insert(
          type: RecordType.lab,
          title: ar
              ? 'تحليل الدم الشامل والسكر التراكمي'
              : 'Full blood count and HbA1c',
          date: DateTime(2024, 6, 1),
          hospital: Value(
            ar
                ? 'مستشفى الملك فيصل التخصصي'
                : 'King Faisal Specialist Hospital',
          ),
          doctor: Value(ar ? 'د. نورة القحطاني' : 'Dr. Noura Alqahtani'),
          createdAt: Value(DateTime(2024, 6, 1)),
          updatedAt: Value(DateTime(2024, 6, 1)),
        ),
      );
  await db
      .into(db.records)
      .insert(
        RecordsCompanion.insert(
          type: RecordType.visit,
          title: ar ? 'زيارة عيادة الغدد الصماء' : 'Endocrinology clinic visit',
          date: DateTime(2024, 5, 20),
          hospital: Value(ar ? 'مستشفى الحبيب' : 'Habib Hospital'),
          createdAt: Value(DateTime(2024, 5, 20)),
          updatedAt: Value(DateTime(2024, 5, 20)),
        ),
      );
  await db
      .into(db.records)
      .insert(
        RecordsCompanion.insert(
          type: RecordType.prescription,
          title: ar ? 'وصفة الميتفورمين' : 'Metformin prescription',
          date: DateTime(2024, 5, 20),
          createdAt: Value(DateTime(2024, 5, 20)),
          updatedAt: Value(DateTime(2024, 5, 20)),
        ),
      );
  final met = await db
      .into(db.medicines)
      .insert(
        MedicinesCompanion.insert(
          name: ar ? 'ميتفورمين ممتد المفعول' : 'Metformin extended release',
          dose: Value(ar ? '٥٠٠ ملغ' : '500 mg'),
          form: Value(ar ? 'قرص' : 'Tablet'),
          timesOfDay: ['08:00', '20:30'],
          startDate: DateTime(2024, 1, 1),
          recordId: Value(lab),
        ),
      );
  await db
      .into(db.medicines)
      .insert(
        MedicinesCompanion.insert(
          name: ar ? 'فيتامين د' : 'Vitamin D',
          dose: Value(ar ? '٥٠ ألف وحدة' : '50,000 IU'),
          timesOfDay: ['14:00'],
          startDate: DateTime(2024, 1, 1),
        ),
      );
  await db
      .into(db.doseLogs)
      .insert(
        DoseLogsCompanion.insert(
          medicineId: met,
          scheduledAt: DateTime(2024, 6, 15, 8),
          takenAt: Value(DateTime(2024, 6, 15, 8, 5)),
        ),
      );
  await db
      .into(db.appointments)
      .insert(
        AppointmentsCompanion.insert(
          title: ar
              ? 'متابعة عيادة القلب والأوعية الدموية'
              : 'Cardiology follow-up appointment',
          scheduledAt: DateTime(2024, 6, 18, 10, 30),
          hospital: Value(
            ar
                ? 'مستشفى الملك فيصل التخصصي'
                : 'King Faisal Specialist Hospital',
          ),
          doctor: Value(ar ? 'د. خالد العتيبي' : 'Dr. Khalid Alotaibi'),
        ),
      );
}
