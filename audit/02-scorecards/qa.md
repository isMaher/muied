# QA scorecard (QA Lead)

Static review of branch `audit`, 2026-12-20. I did not run the suite; the orchestrator's baseline run is in `05-changelog.md`. Counts come from `grep` over `test/`: 27 files, about 124 test cases, 0 golden files, no `integration_test/` folder.

**Overall: 6/10.** Unit and widget coverage is good for a one-developer app. The scheduling math, repositories, v1→v2 migration, Doctor.AI client, emergency banner, PDF bytes and Arabic no-overflow layouts all have tests. The gaps are where the app touches the OS: real alarms, timezones, reboot, the lock lifecycle and files on disk. Those are the places a medication app fails its users. Two code bugs showed up while mapping tests (Q1, Q2); both would put a reminder at risk.

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Reminder correctness | 4 | Medisafe and MyTherapy keep firing reminders when the app is not opened, and handle travel across timezones (ASSUMPTION, from their help pages). | `lib/core/notifications/schedule.dart:26`, 7-day window; resync runs only at launch and on save (`lib/main.dart:13`, `medicine_form_page.dart:113`) | Q1, Q2, Q3 | Background refresh and day-rollover; tests with a fake clock and timezone | M | 5 |
| Unit coverage of logic | 8 | – | `test/core/notifications/schedule_test.dart` (8 cases), `test/core/db/*` (5 files), `test/features/records/search_normalize_test.dart` | Q7 | Add edge cases: DST day, end-date day, ID ranges | S | 3 |
| Widget / screen coverage | 7 | – | Every feature folder has a test file. Arabic 360×690 overflow groups in reminders, doctor_ai, share, records | Q6 | RTL goldens for 6 key screens | M | 3 |
| Data safety (migration, delete) | 6 | Apple Health never loses records on update (ASSUMPTION) | `test/core/db/migration_test.dart` builds v1 by hand. No drift schema snapshots. `LocalAttachmentStore` has no test (only a fake, `test/features/records/records_test_utils.dart`) | Q4, Q5 | `drift_dev schema dump` + `schema steps` migration tests; temp-dir test for the real store | M | 4 |
| Integration / device | 1 | Leaders run device farms (ASSUMPTION) | No `integration_test/`, no `LocalNotificationService` or `initReminders` test, no lock lifecycle test | Q3, Q8 | One `integration_test` smoke run on an emulator | M | 4 |
| Flakiness risk | 7 | – | Clock providers exist (`reminderClockProvider`, `homeClockProvider`), and no test calls `DateTime.now()`. Widgets still call it directly in 5 places. 28 `runAsync` uses. | Q9 | One app-wide `clockProvider`; ban `DateTime.now()` in `lib/` with a lint or grep check | S | 2 |

## Issues (max 10)

| # | Sev | Issue | Evidence (file:line) | Fix | Effort | Impact |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | 🔴 | **Reminders stop after 7 days if the app is not opened.** Alarms are scheduled only 7 days ahead and refreshed only at launch or when a form is saved. A patient on a long course who relies on the notification (the whole point) gets silence on day 8. No test covers it. | `lib/core/notifications/schedule.dart:26` (`days = 7`); `lib/features/reminders/reminders_sync.dart:80-87`; only callers `lib/main.dart:13`, `medicine_form_page.dart:113`, `appointment_form_page.dart:150,172` | Use `matchDateTimeComponents: DateTimeComponents.time` daily repeats for open-ended medicines, or reschedule from the boot receiver plus a daily WorkManager job. Also resync on `AppLifecycleState.resumed`. Test: fake clock at day 0, then assert alarms exist for day 8. | M | 5 |
| Q2 | 🟠 | **"Today" freezes at the time the provider was first built.** `now` is read once in each provider and never changes. Left open past midnight, the app shows yesterday's doses, and "next dose" and the upcoming appointments go stale. | `lib/features/reminders/reminders_providers.dart:24-25`; `lib/features/home/home_data.dart:47,55,63` | A `StreamProvider` clock that ticks every minute and at midnight, watched by these providers. Test: advance the fake clock past 00:00 and expect the list to change. | S | 4 |
| Q3 | 🟠 | **No test for the real notification path.** No test covers `LocalNotificationService.schedule`, `TZDateTime` conversion, timezone change, the UTC fallback or reboot reschedule. Travel (Riyadh to London) keeps the old absolute instants, and nothing listens for `TIMEZONE_CHANGED`. | `lib/core/notifications/notification_service.dart:86-109,151-183`; `android/app/src/main/AndroidManifest.xml:33-40` (boot receiver present, no timezone receiver) | Wrap the plugin behind a thin adapter and unit-test the `TZDateTime` it receives for `Asia/Riyadh`, `Europe/London` on the DST days (2026-03-29, 2026-10-25) and the UTC fallback. Resync on resume when `FlutterTimezone` changes. Manual device check for reboot (see plan). | M | 4 |
| Q4 | 🟠 | Migration test uses a hand-written v1 schema, not the shipped one. A future v3 has no safety net, and there is no test that data survives v1→v2 (only dedupe and column add). | `test/core/db/migration_test.dart:9-33`; `lib/core/db/database.dart:18-44` | `dart run drift_dev make-migrations` (schema JSON per version in `drift_schemas/`), then generated step tests with seeded rows checked after upgrade. | M | 4 |
| Q5 | 🟠 | Attachment delete is tested only against a fake store. Files are deleted before the row, one by one, with no transaction. A crash midway leaves rows that point at missing files. Orphan files are never swept. | `lib/features/records/records_controller.dart:84-91,148-149`; `lib/features/records/data/attachment_store.dart:42-46`; fake in `test/features/records/records_test_utils.dart` | Test `LocalAttachmentStore` against `Directory.systemTemp.createTempSync()`. Delete rows in a transaction first, then files. Add a startup sweep for orphan files, with a test. | S | 3 |
| Q6 | 🟡 | No golden tests. RTL correctness is checked only by "no overflow" and one `TextDirection.rtl` assert. A mirrored icon or a swapped padding would pass. | `test/app/shell_test.dart:9-12`; `grep matchesGoldenFile test` returns 0 | `matchesGoldenFile` for Home, Reminders, Record detail, Share, SOS and Doctor.AI in `ar` and `en`, light and dark, at 360×690. Load the IBM Plex font in tests so text renders. Run goldens on one pinned OS (CI Linux) only. | M | 3 |
| Q7 | 🟡 | Edge cases in scheduling are untested: notification ID ranges collide once a medicine id reaches 1000 (`100000 + 1000*100` = `200000`, the first appointment id); iOS keeps only 64 pending notifications, while 7 days × many doses goes past that. | `lib/core/notifications/schedule.dart:6-10,45`; `test/core/notifications/schedule_test.dart:76` | Test the boundaries. Use disjoint ranges (for example `medicineId * 1000`) or a hash. On iOS cap the horizon so the total stays ≤ 60. | S | 2 |
| Q8 | 🟡 | The lock is tested only for "blocks until auth" and "transparent when off". Re-lock on `paused`, resume re-prompt, a failed or cancelled biometric, and the cold start with the lock on are all untested. | `lib/core/lock/lock_gate.dart:46-55`; `test/core/lock/lock_gate_test.dart:27,41` | `tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused)` then `resumed`; a fake `LockService` returning false. | S | 3 |
| Q9 | 🟡 | Flaky patterns. Widgets call `DateTime.now()` directly (5 places), so tests of those screens depend on the wall clock (birthdays, greeting by hour, midnight). Fixed `pump(Duration)` waits and many `runAsync` calls are timing-sensitive. | `lib/features/profile/profile_page.dart:132`; `lib/features/more/more_page.dart:126`; `lib/features/doctor_ai/doctor_ai_page.dart:58`; `lib/features/records/record_form_page.dart:53,98`; `lib/ui/fields.dart:250`; `test/features/home/home_page_test.dart:95,99` | One `clockProvider` used everywhere; a CI grep that fails on `DateTime.now()` in `lib/` outside it; run the suite 3× (`flutter test --test-randomize-ordering-seed random`) to flush order dependence. | S | 2 |
| Q10 | 🟡 | Emergency detection misses common Arabic spellings: `الم` without hamza, `ضيق في التنفس`, `ما اقدر اتنفس`. Only exact phrases are tested. A missed banner is the worst false negative in the app. | `lib/features/doctor_ai/emergency_detector.dart:1-26`; `test/features/doctor_ai/doctor_ai_test.dart:64` | Run input through the existing `normalizeForSearch` (`lib/features/records/search_normalize.dart`) before matching, and add a table-driven test of 30+ phrases, dialect included. | S | 4 |

## Map: lib feature → tests

| lib/ | Tests | Gap |
| --- | --- | --- |
| core/notifications (schedule, service) | `schedule_test.dart`, `reminders_test.dart` (fake service) | Real plugin, timezone, DST, reboot, horizon (Q1, Q3, Q7) |
| core/db | `migration_test.dart`, `records_migration_test.dart`, 3 repo tests | Schema snapshots (Q4) |
| core/lock | `lock_gate_test.dart`, `settings_page_test.dart` | Lifecycle (Q8) |
| features/reminders | `reminders_test.dart`, `countdown_test.dart` | Midnight rollover (Q2) |
| features/records | `records_controller_test.dart`, `records_pages_test.dart`, `search_normalize_test.dart` | Real file store (Q5), image preview |
| features/share | `share_page_test.dart` (non-empty bytes, exclusion, ar layout) | PDF content (text extraction), large data set |
| features/doctor_ai | `doctor_ai_test.dart` (22 cases) | Arabic phrase table (Q10) |
| features/home, sos, profile, settings, onboarding, more | one test file each | Goldens (Q6); SOS dial intent |
| ui/ | `components_test.dart` | Goldens |
| app/router, main.dart | `shell_test.dart` | Notification tap → route (known open item) |

## Critical-path test plan

Priority order. P0 blocks a store release.

| # | Path | Level | Test | Priority |
| --- | --- | --- | --- | --- |
| 1 | Dose reminder fires at the right local time | unit + device | Adapter test: `07:00 Asia/Riyadh` → `TZDateTime` 04:00 UTC. Device: set a dose 2 min ahead, lock the screen, and confirm the alert with Doze forced (`adb shell dumpsys deviceidle force-idle`) | P0 |
| 2 | Reminders keep firing with the app closed > 7 days | unit + device | Fake clock day 0 → alarms exist on day 8 (Q1). Device: `adb shell cmd alarm` / `dumpsys alarm \| grep mouid` after a simulated week | P0 |
| 3 | Reboot reschedule | device | Schedule, `adb reboot`, then confirm `dumpsys alarm` still lists the app's alarms and the alert fires | P0 |
| 4 | Timezone / DST change | unit + device | Unit: `Europe/London` 2026-03-29 01:30 does not exist; 2026-10-25 01:30 happens twice. Device: change the zone in settings, then resume, then check the resync | P1 |
| 5 | "Taken" from the notification, app killed | widget + device | Existing idempotency test, plus: the app's Today list shows taken after resume (the background isolate writes through a separate connection; drift streams on the main isolate are not notified) | P1 |
| 6 | DB migration v1→v2 (and every future step) | unit | drift schema snapshots + seeded data survives | P0 |
| 7 | Attachment add / delete / record delete | unit (temp dir) | No orphan files, no dangling rows, after a simulated crash between the steps | P1 |
| 8 | PDF export | unit | Extract text (for example `pdftotext` in CI, or check the `pw.Document` tree) and assert profile, chosen records and active medicines are there in `ar` and `en`; 200-record export finishes | P1 |
| 9 | App lock | widget | Paused → resumed re-prompts; a cancelled auth keeps the lock; cold start with the lock on | P0 |
| 10 | Doctor.AI emergency banner | unit + widget | 30+ phrase table in Arabic and English, plus negative cases ("chest pain last year?" is still flagged on purpose) | P0 |
| 11 | RTL goldens | golden | 6 screens × ar/en × light/dark | P2 |
| 12 | SOS dial | widget | `url_launcher` fake receives `tel:997` (known pain point: banner does not dial) | P0 |

**Regression suite.** Every PR runs `flutter analyze` and the whole of `flutter test` (about 124 cases now, fast, with no device). Before each release: goldens, plus `integration_test/smoke_test.dart` on an API 34 emulator (onboarding → add medicine → alarm listed → add record with attachment → share PDF → lock on and off), plus the device checklist for rows 1–5, run by hand and logged in the release notes.
