# 02 · Scorecard · Software Architect

Lens: module boundaries, state management (Riverpod 3), routing (go_router), and how the code can grow without a rewrite.

Overall: **6/10**. Feature folders, repository classes and test seams are in place. The weak spots: `core` depends on features, time-based providers never refresh, notifications are cut off from the router, and there are two localization systems.

Severity: 🔴 must fix · 🟠 fix soon · 🟡 plan · 🟢 fine.

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Routing: notification deep links | 3 | Medisafe opens the dose card from the notification; Apple Health opens the medication log | `lib/core/notifications/notification_service.dart:52` returns early unless the action is "Taken"; plain taps do nothing. The appointment payload `appointment|<id>` (`lib/features/reminders/reminders_sync.dart:51`) is never read. No `getNotificationAppLaunchDetails()` anywhere in `lib/`, so a cold start from a notification is lost too. | 🔴 Tapping a reminder opens the app on Home, not on the dose or appointment. Known. | Add `core/notifications/notification_router.dart`: map payload to location (`dose|m|t` → `/reminders?dose=m:t`, `appointment|id` → `/reminders/appointment/id`). Foreground: `ref.read(routerProvider).go(...)` from `onResponse`. Cold start: read launch details in `initReminders` and `go` after the first frame. Unit-test the mapping. | S | 5 |
| Riverpod: time-based providers | 4 | Leaders refresh "next dose" live | `now` is read once when each provider builds: `lib/features/home/home_data.dart:47,55,63`, `lib/features/reminders/reminders_providers.dart:25`, `lib/features/sos/sos_page.dart:18`, `lib/features/share/share_page.dart:33`. None is `autoDispose`, and nothing ticks: no `Timer`, `Stream.periodic` or resume hook in `lib/`. | 🟠 "Next up" on Home keeps showing a dose whose time has passed. Today's dose list keeps yesterday after midnight. Past appointments stay in "upcoming" until the app is killed. | One `nowProvider` (`StreamProvider<DateTime>` that emits each minute on the minute and on `AppLifecycleState.resumed`). Time-based providers `ref.watch` it and become `autoDispose`. Tests override it, which replaces `homeClockProvider` and `reminderClockProvider`. | S | 4 |
| Module boundaries: `core` → `features` | 5 | Clean layering: `core` has no feature imports | `lib/core/db/providers.dart:3-6` imports four feature repositories. `lib/core/notifications/notification_service.dart:13-14` imports `MedicinesRepository` and `RemindersStrings`. | 🟠 `core` cannot be reused or tested without the features. Every new repository touches `core`. | Move each repository provider next to its repository (`features/x/data/x_repository.dart`). Pass the "Taken" handler and channel names into `LocalNotificationService` from `features/reminders`. | S | 3 |
| Module boundaries: feature → feature | 6 | Shared UI in `ui/`, shared data through providers | `lib/features/sos/sos_page.dart:8` and `lib/features/share/share_page.dart` import `home/home_data.dart`; `profile`, `settings`, `share` and `sos` import `more/more_kit.dart`; `onboarding_page.dart` imports `profile/profile_page.dart`; `settings_page.dart` imports `doctor_ai/ai_settings_section.dart`. Three providers watch the same profile stream: `home_data.dart:75`, `more_page.dart:14`, and the one SOS borrows from home. | 🟡 Cross-feature imports make `home` and `more` hidden shared libraries. | Move `more_kit.dart` to `ui/kit/`. Expose one `profileProvider` from `features/profile`. Keep the `ai_settings_section` import (settings composing feature sections is fine) but name it as the feature's public API. | S | 2 |
| Localization architecture | 4 | One source of truth per string, translators edit ARB | ARB plus gen-l10n exists (`lib/l10n/`, `l10n.yaml`), but 9 feature classes hard-code `_t(en, ar)` pairs (`lib/features/records/records_strings.dart:6,19`). `lib/core/lock/lock_gate.dart:62,82,89` hard-codes strings inline. | 🟠 Two systems; adding a third language means editing Dart in nine places. Notification text cannot use either system without a `BuildContext`. | Move strings into ARB a feature at a time. For notifications, use `lookupAppLocalizations(Locale(code))`, which needs no context. | M | 3 |
| Riverpod: state and lifetimes | 6 | n/a | Good: Notifier/AsyncNotifier, `ref.mounted` checks (`lib/features/doctor_ai/chat_controller.dart:74,80`), router built once with `refreshListenable` (`lib/app/router.dart:61-75`). Weak: `recordProvider` re-runs `get(id)` on every change to the whole records table (`lib/features/records/records_controller.dart:67-71`). `AiConfigNotifier.build` returns defaults and loads later (`lib/features/doctor_ai/ai_config.dart:69-72`), so a message sent in the first moment sees "not configured". `MouidApp` has no error branch for settings (`lib/app/app.dart:23-30`): if `SharedPreferences` throws, the app stays blank. | 🟡 Several small correctness gaps. | `recordProvider`: `select(...).watchSingleOrNull()`. `AiConfigNotifier` → `AsyncNotifier`. Add an error screen to `MouidApp`. Make screen-scoped stream providers `autoDispose`. | S | 3 |
| Dead and duplicated code | 6 | n/a | `AppSettings.aiEndpoint/aiModel/setAi` (`lib/app/settings.dart:13-17,103-109`) duplicates `AiConfig` and nothing calls it. `lib/app/placeholder_page.dart` is unused. `RecordsRepository.watchAll(query:)` builds SQL search (`lib/features/records/data/records_repository.dart:24-34`) that the app never uses: it filters in Dart (`records_controller.dart:43-46`). Two "next dose" rules: `home_data.dart:18-44` and `core/notifications/schedule.dart:26-46`. "Task N" build-process comments in `lib/app/router.dart:23-59`. | 🟡 Two sources of truth for AI settings and for dose timing will drift apart. | Delete the dead code. Make `computeNextDose` call `nextDoseTimes(m, now, days: 2)`. | S | 2 |
| Startup orchestration | 5 | Permission asked in context, after value is shown | `lib/main.dart:13` → `lib/features/reminders/reminders_sync.dart:80-87` asks for notification and exact-alarm permission at launch, before onboarding. The exact-alarm request opens a system settings screen (`lib/core/notifications/notification_service.dart:122-127`). | 🟠 First-run users get a permission prompt and a settings screen before they know what the app is. Known. | Split `initReminders` into `init()` + `resync()` at startup and `ensurePermission()` called from the first medicine or appointment save, plus the onboarding reminders step. | S | 4 |
| Data access layering | 7 | n/a | Repositories wrap drift; UI receives drift data classes directly (`Record`, `Medicine`). | 🟢 Right-sized for 6 tables and one developer. Separate domain models would only add mapping code. | Keep. Add domain types only where logic needs them (for example a `DoseSlot`, already there). | — | 1 |

## Target architecture

Keep the stack (Riverpod 3, go_router, drift). Tighten the layering:

```
lib/
  app/            composition root: main wiring, router, theme, settings, error boundary
  core/           no feature imports
    db/           AppDatabase, migrations, schema snapshots
    clock/        nowProvider (minute ticks + resume)
    notifications/ NotificationService, NotificationRouter (payload → location), ids
    platform/     uriLauncherProvider, SecretStore, LockService, Diagnostics log
    backup/       export/import of DB + attachments
  ui/             design system + shared kit (absorbs features/more/more_kit.dart)
  l10n/           ARB only (all features)
  features/<f>/
    data/         repository + its providers
    application/  Notifiers/controllers (records_controller, chat_controller, reminders_sync)
    presentation/ pages and widgets
```

Rules: `features` may import `core`, `ui`, `l10n`; `core` imports nothing from `features`; a feature imports another feature only through a provider, never a page or widget. Enforce this with a small test that scans imports (no extra dependency needed).

## Incremental migration path (each step ships on its own, tests stay green)

1. **Safety fixes first.** Make "Call 997" dial. Add notification tap routing. Ask for permission in context. (S each)
2. **`nowProvider`.** Add it, move Home, Reminders, SOS and Share onto it, delete the two clock providers. (S)
3. **Invert `core` → `features`.** Move repository providers into features. Inject the "Taken" handler and channel names into the notification service. Add the import-rule test. (S)
4. **Reminder engine.** Daily repeating notifications plus resync on resume; notification text from `AppLocalizations` in the app's locale; resync when the locale changes. (M, see `backend.md`)
5. **Backup.** `core/backup` export and import. (M)
6. **Strings.** Move one feature's `*_strings.dart` into ARB per PR, Records first (the largest). (M total, S per PR)
7. **Shared kit.** Move `more_kit.dart` into `ui/kit/`, one `profileProvider`, delete dead code. (S)
8. **Folder split.** Create `application/` and `presentation/` inside each feature only when a feature passes about 1.5k lines. Today only `reminders` and `records` are near that. (S per feature)
