# DevOps / SRE scorecard

Static review of branch `audit`, 2026-12-20. Files read: `.github/workflows/ci.yml`, `android/app/build.gradle.kts`, `android/gradle.properties`, `android/.gitignore`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`, `analysis_options.yaml`.

**Overall: 3/10.** There is a sensible CI job (pub get, codegen, l10n, analyze, test), and the keystore files are git-ignored. Everything after "tests pass" is missing. CI has never run, there is no release build, the release build is debug-signed, the version is fixed at `1.0.0+1`, and there is no crash reporting, logging or rollback plan. For a medication app, a silent crash in the alarm code is the outage that matters, and today nobody would know it happened.

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CI | 4 | Leaders gate every PR on lint, tests and a release build (ASSUMPTION) | `.github/workflows/ci.yml:1-22`. Has not run: GitHub account locked for billing (kickoff baseline) | D1, D5 | Fix billing; add a build step, a timeout, `permissions` and `concurrency` | S | 5 |
| Release pipeline | 1 | Medisafe / MyTherapy ship through Play tracks with staged rollout (ASSUMPTION) | No release workflow under `.github/workflows/`; no fastlane; no CHANGELOG | D3 | Tag-triggered workflow → signed AAB → Play internal track | M | 4 |
| Signing and versioning | 2 | – | `android/app/build.gradle.kts:33-38` signs release with the debug key; `pubspec.yaml:19` `version: 1.0.0+1` | D2, D4 | Upload key + Play App Signing; version from the tag | S | 5 |
| Crash reporting and logging | 1 | Leaders run Crashlytics or Sentry (ASSUMPTION) | No `FlutterError.onError`, no `PlatformDispatcher.instance.onError`, no zone guard; one `debugPrint` in the whole app (`lib/core/notifications/notification_service.dart:94`) | D6, D7 | Local crash log + opt-in export; opt-in Sentry with PII scrubbing | M | 4 |
| Rollback and monitoring | 1 | Play staged rollout + Android vitals; halt the rollout on crash spikes | Not in the store; no vitals; DB migration is forward-only (`lib/core/db/database.dart:18-44`) | D8, D9 | Staged rollout runbook; migration rules that keep rollback safe | S | 4 |
| Build hardening | 5 | – | Flutter default R8 shrinking on release; no `--obfuscate --split-debug-info`; `org.gradle.jvmargs=-Xmx8G` (`android/gradle.properties:1`) | D10 | Obfuscate and keep symbols per release; lower the Gradle heap for the laptop and CI | S | 2 |

## Issues (max 10)

| # | Sev | Issue | Evidence (file:line) | Fix | Effort | Impact |
| --- | --- | --- | --- | --- | --- | --- |
| D1 | 🔴 | **Owner action: CI has never run.** GitHub reports "account is locked due to a billing issue", so no commit on `main` has been checked by a machine. | `.github/workflows/ci.yml`; `audit/00-kickoff.md` baseline table | 🚨 The owner fixes billing at github.com/settings/billing (public repos get free Actions minutes once the lock is cleared). Until then, run `flutter analyze && flutter test` locally before each push and log the result in `05-changelog.md`. | S | 5 |
| D2 | 🔴 | **Release build signed with the debug key.** Play rejects debug-signed bundles. Any APK shared this way cannot be updated later by a properly signed build (signature mismatch means uninstall, and uninstall means the user's local health data is lost). | `android/app/build.gradle.kts:33-38` | Create an upload keystore (outside the repo); read `key.properties` in Gradle (already ignored, `android/.gitignore` `key.properties`, `**/*.jks`); enroll in Play App Signing. In CI, store the keystore as a base64 secret. Fail the release build when `key.properties` is missing, rather than falling back to debug. | S | 5 |
| D3 | 🟠 | No release workflow. Nothing builds an AAB, keeps symbols, or uploads to Play. | `.github/workflows/` holds only `ci.yml` | `release.yml` on tag `v*`: `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --build-name=${TAG#v} --build-number=$GITHUB_RUN_NUMBER`; upload the AAB and symbols as artifacts; `r0adkll/upload-google-play` to the `internal` track. Promote by hand. | M | 4 |
| D4 | 🟠 | The version never moves. `versionCode` comes from `+1`, and Play needs it to rise on every upload. | `pubspec.yaml:19`; `android/app/build.gradle.kts:29-30` | SemVer tags; `--build-number` from the CI run number (or `git rev-list --count HEAD`); a CHANGELOG section per tag. | S | 3 |
| D5 | 🟡 | CI gaps: no release build step (Gradle or manifest breaks go unseen), no `timeout-minutes`, no `concurrency` cancel, default token permissions, runs only on `main`, no format check, no coverage. | `.github/workflows/ci.yml:3-22` | Add `permissions: contents: read`, `concurrency: ci-${{ github.ref }}` with `cancel-in-progress`, `timeout-minutes: 20`, `dart format --output=none --set-exit-if-changed lib test`, `flutter test --coverage`, `flutter build apk --debug` (a cheap compile check). | S | 3 |
| D6 | 🟠 | No crash capture at all. A crash in `initReminders` (unawaited, `lib/main.dart:13`) or in the background "Taken" isolate (`notification_service.dart:63-74`) disappears. The user just stops getting reminders. | `lib/main.dart:9-14`; `lib/core/notifications/notification_service.dart:63-74` | Step 1, $0, no network: `FlutterError.onError` + `PlatformDispatcher.instance.onError` write to a rotating `crash.log` (last 200 lines, no record content) in app documents; Settings → "Export diagnostics" shares it. Step 2, optional: Sentry (free tier) **off by default**, opt-in toggle, `sendDefaultPii: false`, `beforeSend` dropping breadcrumbs, user and request data, release tagged. Without opt-in, nothing leaves the device, which keeps the local-first promise. | M | 4 |
| D7 | 🟡 | No structured logging for the parts that fail silently: permission denied, exact alarms refused (falls back to inexact, `notification_service.dart:154,179-181`), timezone fallback, resync count. | `lib/core/notifications/notification_service.dart:94,116-141,154` | A tiny `log()` wrapper (`dart:developer`) that also writes to the D6 local log. Show "Reminders: N scheduled, exact alarms off" in Settings, so users and support can see the state. | S | 3 |
| D8 | 🟠 | There is no rollback for an app that is not in a store yet. Once on Play, a bad release cannot be pulled back from installed phones. A migration that changes the schema makes a downgrade impossible (drift refuses an older `schemaVersion`). | `lib/core/db/database.dart:18-44` | Runbook: internal → closed testing → production at 5% → 20% → 50% → 100%, 24–48 h per step; halt the rollout if Play vitals show a user-perceived crash rate above 1.09% or ANR above 0.47% (Play bad-behavior thresholds); fix forward with a higher `versionCode`. Migrations only add things for one release before anything is dropped, and back up the DB file before `onUpgrade`. | S | 4 |
| D9 | 🟡 | No monitoring of the thing users care about: "did my reminder fire?" | – | Local only: count scheduled vs. delivered (log on alarm fire through the plugin callback) and show a warning card when the app sees missed doses with no alarm on record. Play Console Android vitals once published. | M | 3 |
| D10 | 🟡 | Release symbols are not kept and the Gradle heap is 8 GB, which on the owner's laptop competes with everything else. | `android/gradle.properties:1` | `--obfuscate --split-debug-info` in release (keep the symbols per tag, needed to read a stack trace); `-Xmx4G` is enough for this app (ASSUMPTION; check with `./gradlew assembleRelease --profile`). | S | 2 |

## Owner actions

- 🚨 Fix GitHub billing so Actions run (D1).
- 🚨 Create the upload keystore and keep it, with its passwords, in a password manager. Losing it before Play App Signing is set up means losing the app listing (D2).
- 🚨 Create the Play Console developer account ($25 one-time). That is the only cost, and it breaks the $0 rule, so the owner decides.

## Proposed release flow (once D1 and D2 are done)

1. PR → `ci.yml` (analyze, format, test, debug build) must be green.
2. Merge to `main` → tag `vX.Y.Z` by hand.
3. `release.yml` → signed AAB + symbols as artifacts → Play internal track.
4. Run the device checklist from `qa.md` (reminders, reboot, timezone, lock) on the internal build.
5. Promote to production with a staged rollout (D8). Watch vitals and the opt-in crash reports for 48 h per step.
