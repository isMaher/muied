# Performance scorecard (Performance Engineer)

Static review of branch `audit`, 2026-12-20. Nothing was run on a device. Every number below that is not a file size or a line count is an ASSUMPTION, and each one comes with the command that measures it.

**Overall: 7/10.** The start path is lean: nothing awaits before `runApp`, and drift runs SQLite on its own isolate. The costs come right after the first frame: timezone parsing, a permission dialog and a full cancel-and-reschedule of every alarm all run on the UI isolate. Smaller costs: a 2 MB font that only the PDF uses, PDF building on the UI isolate, and full-size image decoding in the attachment preview.

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Cold start | 7 | Medisafe and MyTherapy show the today list in about 1–2 s on mid-range Android (ASSUMPTION, from store reviews). Android vitals counts a cold start of 5 s or more as excessive. | `lib/main.dart:10-13` calls `runApp` first and starts `initReminders` unawaited. `lib/app/app.dart:24-30` shows a blank `Scaffold` until prefs load. | P1, P2, P3 | Defer reminder init until after the first frame and run it in batches; move the timezone setup off the UI isolate | S | 4 |
| Frame time (jank) | 7 | Apple Health and Medisafe hold 60 fps while scrolling lists (ASSUMPTION). | Records list is lazy (`lib/features/records/records_page.dart:160-175`, `SliverList.separated`). Reminders and chat are eager `ListView(children:)`. | P5, P6, P7 | Use builders for lists that grow; debounce search | S | 2 |
| Memory and images | 6 | Leaders downsample record images (ASSUMPTION). | Thumbnail uses `cacheWidth: 300` (`lib/features/records/record_detail_page.dart:350-352`). Full preview does not (`:70`). The camera picker keeps full resolution (`lib/features/records/data/attachment_picker.dart:56`). | P4 | Set `cacheWidth` on the preview from screen width × DPR; set `maxWidth`/`imageQuality` on the camera picker | S | 3 |
| Heavy work on the UI isolate | 6 | n/a | PDF built and saved on the UI isolate (`lib/features/share/pdf_builder.dart:14-137`). Search runs on every keystroke and filters every record in Dart (`lib/features/records/records_controller.dart:39-46`). | P5, P6 | `Isolate.run` for the PDF; 250 ms debounce plus a SQL `LIKE` prefilter | M | 3 |
| Database | 8 | n/a | `driftDatabase(name: 'mouid')` (`lib/core/db/database.dart:13`) uses a background isolate in drift_flutter 0.3.1. Some queries load whole tables just to take 3 rows or a count (`lib/features/home/home_data.dart:69-72`, `records_controller.dart:50`, `:70`). | P7 | `limit(3)` and `COUNT(*)` in SQL; watch one row for the detail page | S | 2 |
| App size | 6 | Medisafe Android download is about 30–40 MB (ASSUMPTION; check its Play listing). A bare Flutter app is about 6–7 MB per ABI. | `assets/fonts/NotoSans-Regular.ttf` is 2,049,096 bytes and only the PDF uses it (`pdf_builder.dart:25-26`). `timezone/data/latest_all` is imported (`notification_service.dart:8`). | P8 | Subset or replace NotoSans; use `latest_10y` | S | 2 |

## Issues (max 10)

| # | Sev | Issue | Evidence (file:line) | Fix | Effort | Impact |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | 🟠 | First-launch work fights the first frames. `initReminders` runs right after `runApp`. It parses the full timezone DB on the UI isolate, shows the notification and exact-alarm permission dialogs, then cancels and reschedules every alarm. | `lib/main.dart:13`; `lib/features/reminders/reminders_sync.dart:80-87`; `lib/core/notifications/notification_service.dart:88` | Start it from `addPostFrameCallback` after onboarding. Ask for permission only when the first reminder is saved (also a known pain point). | S | 4 |
| P2 | 🟠 | Resync makes two to three platform-channel calls per alarm and runs them one at a time: `canScheduleExactNotifications` inside every `schedule()`, then `zonedSchedule`. Up to 100 alarms per medicine for 7 days, plus `cancelAll`, at every start. | `notification_service.dart:154`; `reminders_sync.dart:28-54`; `lib/core/notifications/schedule.dart:3,45` | Read the exact-alarm flag once per resync. Diff the pending alarms (`pendingNotificationRequests`) against the wanted set instead of cancel-all. | M | 3 |
| P3 | 🟡 | Blank frame at start. The app shows an empty `MaterialApp` until `SharedPreferences` loads, then swaps in a new `MaterialApp.router`, which rebuilds the whole tree. | `lib/app/app.dart:23-31`; `lib/app/settings.dart:57-58` | Load prefs before `runApp` (about one disk read) and pass them in as a provider override, or keep the native splash up until settings resolve. | S | 2 |
| P4 | 🟠 | Full-size decode in the preview. A 12 MP camera photo decodes to about 48 MB of RGBA. The camera picker also saves full-resolution files. | `lib/features/records/record_detail_page.dart:70`; `lib/features/records/data/attachment_picker.dart:56` | `cacheWidth: (MediaQuery.sizeOf(ctx).width * dpr * 2).round()` on the preview; `pickImage(maxWidth: 2560, imageQuality: 85)`. | S | 3 |
| P5 | 🟠 | The PDF is built on the UI isolate: font parsing, `MultiPage` layout and `doc.save()`. A patient with 100+ records will see a frozen Share button. | `lib/features/share/pdf_builder.dart:23-26,56,137`; `lib/features/share/share_page.dart:57` | Load the font bytes on the main isolate, then `Isolate.run(() => buildHealthPdf(...))` (or `compute`). | M | 3 |
| P6 | 🟡 | Search with no debounce. Each keystroke re-subscribes a full-table query and runs `normalizeForSearch` over 7+ fields of every record in Dart. | `lib/features/records/records_page.dart:115`; `lib/features/records/records_controller.dart:39-62` | 250 ms debounce. The repository already has a SQL `LIKE` path (`records_repository.dart:24-34`), so use it as a prefilter. | S | 2 |
| P7 | 🟡 | Queries larger than needed. Home loads every record to show 3. The count loads every row. The detail page re-reads on every change to the records table. | `lib/features/home/home_data.dart:69-72`; `lib/features/records/records_controller.dart:50,70` | `..limit(3)`; `records.id.count()`; `watchSingleOrNull` on the id. | S | 2 |
| P8 | 🟡 | 2 MB Latin font bundled only for the PDF, plus the full timezone DB. The app already ships IBM Plex Sans Arabic, which has Latin glyphs. | `assets/fonts/NotoSans-Regular.ttf` (2.0 MB); `pubspec.yaml` assets; `notification_service.dart:8` | Use IBM Plex for PDF Latin text, or subset NotoSans with `pyftsubset`. Import `timezone/data/latest_10y.dart`. | S | 2 |
| P9 | 🟡 | Eager lists that grow without limit: all past appointments on Reminders, every chat message in Doctor.AI. | `lib/features/reminders/reminders_page.dart:132,173-174`; `lib/features/doctor_ai/doctor_ai_page.dart:90-103` | `ListView.builder` / slivers; cap past appointments (for example the last 10, plus "Show all"). | S | 1 |
| P10 | 🟢 | Good: start path awaits nothing before `runApp`; drift on a background isolate; month-grouped records use slivers; thumbnails are downsampled. | `lib/main.dart:9-14`; `lib/core/db/database.dart:13`; `records_page.dart:160-175`; `record_detail_page.dart:352` | Keep. Add a perf test (below) so it stays this way. | – | – |

## Performance budget

All targets are proposals. Current values are ASSUMPTION until measured.

| Metric | Budget | Leader reference | How to measure |
| --- | --- | --- | --- |
| Cold start to first useful frame (Pixel 6a class, release) | ≤ 1.5 s; never ≥ 5 s (Android vitals "excessive") | Medisafe ~1–2 s (ASSUMPTION) | `adb shell am start -W -n io.github.ismaher.mouid/.MainActivity` (TotalTime), 10 runs after `adb shell am force-stop`; or `flutter run --profile --trace-startup`, then read `build/start_up_info.json` |
| Warm start | ≤ 0.5 s | – | Same as above, without force-stop |
| Frame build + raster, 90th percentile, records scroll with 500 records | ≤ 8 ms build, ≤ 16 ms total at 60 Hz; 0 frames > 32 ms | 60 fps (ASSUMPTION) | `flutter run --profile` + DevTools Performance, or `integration_test` with `binding.traceAction` + `TimelineSummary.writeTimelineToFile` |
| PDF export, 100 records | ≤ 1 s, and no UI frame > 32 ms while it runs | – | DevTools timeline during Share |
| First-launch resync, 5 medicines × 3 times | ≤ 300 ms of UI-isolate time | – | DevTools CPU profiler, `initReminders` span |
| Peak RAM opening a 12 MP photo | ≤ +60 MB | – | DevTools Memory, or `adb shell dumpsys meminfo io.github.ismaher.mouid` |
| Download size per ABI (arm64) | ≤ 15 MB | Medisafe ~30–40 MB (ASSUMPTION) | `flutter build appbundle --analyze-size --target-platform android-arm64`, then open the JSON in DevTools App Size; `bundletool get-size total` |

## Measurement plan (run when the laptop is free, one job at a time, `nice -n 20`)

1. `flutter build apk --release --analyze-size --target-platform android-arm64`: record the size and the top 10 contributors.
2. `flutter run --profile --trace-startup` on a real Android device, 5 cold starts: record the median.
3. Seed 500 records and 10 medicines (a debug-only seed or an `integration_test` fixture). Profile scrolling Records, searching, and Share PDF in DevTools.
4. Add `integration_test/perf_test.dart` with `traceAction` around scroll and PDF export, and keep the summary JSON as the baseline for regressions.
