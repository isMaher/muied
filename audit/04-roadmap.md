# 04 · Roadmap

Date: 2026-12-20. One developer, $0 (no Google Play; GitHub Releases, Obtainium, F-Droid), 2-week sprints. IDs refer to `03-master-backlog.md`. 🚨 = owner approval needed before the item ships. "In progress" items are on local branches and are not re-planned here.

Roles: **Eng** = mobile/Flutter engineer (the owner), **QA**, **Owner** (decisions, accounts, legal text), **Design** (UX/UI/content), **Ops** (CI/release).

## Sprint 0 · Stabilize (weeks 1–2)

Goal: nothing silently fails, the suite is green, and the legal floor exists.

| ID | Item | Owner role | Acceptance criteria | Success metric | Depends on | 🚨 |
| --- | --- | --- | --- | --- | --- | --- |
| IP-1 | Reminders engine (`fix/reminders-engine`) | Eng | **In progress.** Merge after tests: day-8 alarm exists with the app never opened; tap opens the dose/appointment (warm + cold); text in app locale | 0 open-ended medicines without a pending alarm | – | |
| IP-2 | Emergency + Doctor.AI (`fix/emergency-doctor-ai`) | Eng | **In progress.** Merge: `tel:997` test passes; 30+ phrase table green; key never sent to non-https host | 100% of phrase table flagged | – | |
| IP-3 | Platform, lock, crash (`fix/platform-lock-crash`) | Eng | **In progress.** Merge: release APK reaches OpenRouter; signed with upload key; lock-screen Emergency opens read-only SOS; crash log exports | Release build installs and Doctor.AI answers | Owner keystore 🚨 | 🚨 signing key |
| IP-4 | Time and doses (`fix/time-and-doses`) | Eng | **In progress.** Merge: midnight rollover test; Undo/Skip; one time format; one digit system per screen | 0 `DateTime.now()` outside `nowProvider` | – | |
| IP-5 | Records, PDF, contrast (`fix/records-pdf-contrast`) | Eng | **In progress.** Merge: token contrast unit test ≥ 4.5:1; PDF attachments open; PDF off isolate | 0 failing contrast pairs | – | |
| M-01 | Fix GitHub billing | Owner | Actions run on `main` | CI green on every PR | – | 🚨 |
| M-03 | Suite green | Eng/QA | `flutter test` 0 failures, run < 3 min; About-credit hang fixed | 3 consecutive green local runs (random order) | – | |
| M-02 | Auto Backup off | Eng | `allowBackup=false` + `dataExtractionRules` excluding all domains; verified with `adb shell bmgr` | No app data in a Drive backup | Export (M-34) before production | 🚨 |
| M-04 | Privacy policy | Owner + Design | AR/EN page on GitHub Pages; linked from About, onboarding, Doctor.AI setup; matches Data safety answers | Policy URL accepted by Play Console | IP-2 copy | 🚨 |
| M-17 | Terms of Use | Owner + Design | AR/EN; intended-use and not-a-medical-device lines; linked at the onboarding checkbox | Link reachable in 1 tap from onboarding | M-04 | 🚨 |
| M-10 | Rollout runbook + migration rules | Ops | `docs/release.md`: internal → closed → 5/20/50/100%; halt thresholds (crash 1.09%, ANR 0.47%); DB copy before `onUpgrade` | Runbook used for the first release | – | |
| M-13 | drift schema snapshots | Eng | `drift_schemas/` v1–v2; generated step test; `validateDatabaseSchema()` in debug | Every schema change has a step test | – | |
| M-26 | Shared DB across isolates | Eng | `shareAcrossIsolates: true`; Taken from a notification appears on Today without restart (test) | 0 stale "not taken" after a notification action | IP-1 | |
| M-29 | Device reliability matrix | QA | Checklist run on emulator API 34 + one Samsung + one Xiaomi: Doze, reboot, swipe-away, timezone, DST; `integration_test/smoke_test.dart` | ≥ 99% of test alarms fire within 1 min (exact) / 15 min (inexact) | IP-1 | |

**Exit:** five branches merged, suite and CI green, policy and terms live, Auto Backup off.

## Sprint 1 · Quick wins (weeks 3–4)

Each item ≤ 1 person-day.

| ID | Item | Owner role | Acceptance criteria | Success metric | Depends on | 🚨 |
| --- | --- | --- | --- | --- | --- | --- |
| M-05 | Arabic launcher name | Eng | «مُعِدّ» under an Arabic device locale on Android and iOS | Name correct in both locales | – | 🚨 |
| M-06 | Phone numbers LTR | Eng | Numbers render "+966 5x…" in RTL (widget test) | 0 reordered numbers | – | |
| M-07 | Prefill first dose time | Eng | New medicine starts with the next full hour | Add-medicine taps 5 → 3 | – | |
| M-08 | "Unknown" blood type | Eng | `bloodUnknown` shown, never "?" | – | – | |
| M-09 | Positioning + free promise | Design + Owner | One line in README, onboarding step 2, About; rule in CONTRIBUTING | Line reused in the listing (M-44) | – | 🚨 |
| M-12 | Unsaved-changes guard | Eng | Back on a dirty form asks to discard (3 forms) | 0 silent drops in usability tests | – | |
| M-14 | SOS launcher shortcut | Eng | Long-press icon → "SOS" → lock-screen Emergency or SOS page | Time to dial 997 from home screen ≤ 3 taps | IP-3 | |
| M-15 | Home rows + `push` | Eng | Rows open the item; Back returns Home | – | – | |
| M-16 | Send feedback | Eng | Prefilled email/GitHub issue with version and device; user sees text; crash log optional | First feedback received in closed test | IP-3 | |
| M-18 | Emergency phrases sign-off | Owner | Native/clinician reviewed list committed with reviewer and date | 0 known misses in the reviewed list | IP-2 | 🚨 |
| M-19 | Settings before `runApp` | Eng | No blank frame; error screen when prefs fail (test) | Cold start ≤ 1.5 s (perf budget) | – | |
| M-20 | Onboarding → first medicine | Design + Eng | Last onboarding step opens the medicine form | Activation ≥ 60% in sessions (M-40) | IP-1 | |
| M-21 | Tab «المساعد» | Design | Arabic tab label; "Doctor.AI" as subtitle | – | – | 🚨 |
| M-22 | Search fixes | Eng | ✕ clears; "Clear filters" clears query; 250 ms debounce | 0 dead-end empty states | – | |
| M-23 | Doctor.AI consent sheet | Design + Owner | Shown once before the first message (not for own Ollama); stored with date; withdraw in Settings | 100% of first messages after consent | M-04 | 🚨 |
| M-24 | Lock-on privacy | Eng | With lock on: `FLAG_SECURE`, lock-screen notifications say "Time for your medicine" | Recents thumbnail blank (manual check) | IP-3 | |
| M-25 | Cache purge | Eng | `cache/share/` and picker temp empty after restart (test) | 0 plain medical files in cache | – | |
| M-30 | About hygiene | Eng + Owner | Runtime version; licences page with OFL; "not affiliated" line; written OK from named people | Version in About = build version | – | 🚨 |
| M-31 | Lock robustness | Eng | Passcode removed → offer to turn lock off; enable only if enrolled; lock overlay keeps the form during camera | 0 lockouts in QA matrix | IP-3 | 🚨 |
| M-32 | CI hardening | Ops | permissions, concurrency, timeout, format, debug build, coverage, OSV; grep checks fail on `Colors.white`, `DateTime.now()`, core→features | CI < 10 min | M-01 | |
| M-35 | Copy pass | Design | Glossary in `docs/design/`; grammar fixes; no "endpoint"/"API key" in user copy; editable starters; one greeting; unslop scan | 0 glossary violations (grep) | IP-4 | |
| M-37 | a11y quick pass | Eng | `androidTapTargetGuideline` passes on all screens; field borders ≥ 3:1 | Guideline tests green | IP-5 | |
| M-46 | Cleanup | Eng | Dead code gone; one next-dose rule; one icon map and back button; NotoSans and `cupertino_icons` removed | arm64 download −2 MB | – | |

## Sprints 2–3 · Parity with the leaders (weeks 5–8)

Target: close rows 2–8 and 25 of the parity matrix and reach a public test on GitHub Releases.

### Sprint 2

| ID | Item | Owner role | Acceptance criteria | Success metric | Depends on | 🚨 |
| --- | --- | --- | --- | --- | --- | --- |
| M-34 | Encrypted export + restore + "Back up now" card | Eng | Round-trip test (DB + attachments) equal; wrong passphrase rejected; older schema migrates; Home card monthly | 100% round-trip; ≥ 50% of closed testers export once | M-13 | 🚨 |
| M-27 | Reminder health check | Eng + Design | Shows notifications, exact alarms, battery, next alarm; "Send test reminder"; each ✗ opens the right setting | "Reminder didn't fire" < 10% of feedback | IP-1 | |
| M-28 | Snooze + iOS category | Eng | Snooze 10 min on Android and iOS; iOS shows Taken and Snooze | Doses logged from notification ≥ 50% | IP-1, IP-4 | |
| M-38 | Adherence history + "Your week" | Eng + Design | 7/30/90 views; % per medicine; unlimited local history | Weekly adherent patients (North Star) visible on device | IP-4 | |
| M-39 | Delete all my data | Eng | Typed confirmation; DB, attachments, cache, prefs, secure storage, notifications cleared; back to onboarding (test) | 0 leftover files (test) | M-34 offered first | 🚨 |
| M-11 | Free distribution channels | Owner + Ops | Signed APKs + `SHA256SUMS.txt` on GitHub Releases; Obtainium install steps in README; F-Droid request opened; IzzyOnDroid decision made (`docs/distribution.md`) | 20 testers installed from GitHub/Obtainium; 14 days of testing | M-04, IP-3, M-33 | 🚨 |
| M-33 | Release workflow | Ops | Tag → signed AAB + symbols → internal track | One tagged release reaches testers | M-01, IP-3 | |
| M-40 | 5 user sessions | Design | Script from user-research.md; 2 users 60+; notes without health data | Add-medicine ≤ 60 s; dial 997 ≤ 10 s | M-20 | |
| M-41 | Settings IA + Share entry points | Design + Eng | One Settings row; Share from Records and record detail | Share PDF taps 4 → 2 | – | |
| M-42 | Help / FAQ | Design | 8 AR/EN answers, linked from Settings and the health check | – | M-27 | |
| M-45 | Screen-reader pass | Eng | TalkBack walkthrough of 6 core flows with no unnamed control; live regions | 0 unnamed controls | IP-5 | |

### Sprint 3

| ID | Item | Owner role | Acceptance criteria | Success metric | Depends on | 🚨 |
| --- | --- | --- | --- | --- | --- | --- |
| M-48 | Flexible schedules | Eng | Every N days, weekdays, every N hours, as needed (logged, no alarm); schema v3 with snapshot test | Closed-test schedule complaints = 0 | M-13, IP-1 | 🚨 |
| M-47 | One follow-up alert | Eng | One-off 30 min after an unconfirmed slot; cancelled on Taken/Skip; never repeats | Taken-within-1-h rate up vs. Sprint 2 | IP-1, M-28 | |
| M-44 | Store listing (Fastlane) | Design + Owner | `fastlane/metadata/android/{ar,en-US}`: titles, descriptions, changelog, icon (done); 8 screenshots each with demo data (owner) | Listing text reused on GitHub, F-Droid, Galaxy Store, AppGallery | M-11, M-09 | 🚨 |
| M-43 | In-app review prompt | Eng | Rules from aso.md; never after SOS or a missed dose | ≥ 4.5★ average | M-11 | 🚨 |
| M-50 | Text scaling 200% | Eng | Widget tests at `TextScaler.linear(2)` 360×690, no overflow on 6 screens | 0 overflows | – | |
| M-51 | RTL goldens | QA | 6 screens × ar/en × light/dark on CI Linux | Goldens gate PRs | M-32 | |
| M-53 | PDF upgrades | Eng | Optional images and adherence table; store QR | Doctor PDF shares/month ≥ 1 per 10 active users | M-38, M-11 | |
| M-54 | Strings → ARB | Eng | All `*_strings.dart` gone; ICU plurals; untranslated check in CI | 0 `_t(` calls | M-35 | |
| M-56 | Layering | Eng | `core` has no `features` imports (test); `ui/kit` | Import test green | – | |
| M-58 | Design-system migration | Eng + Design | All screens on `lib/ui`; feature kits deleted; one button set | 0 `*Button` classes in `features/` | M-56 | |

**Exit (parity):** reminders fire for 30+ days untouched, snooze/skip/history/flexible schedules work, export/restore exists, public test release live. Health score ≥ 75.

## Sprint 4+ · Differentiation bets

Where Muied can beat Medisafe, MyTherapy, Sehhaty and Ada: none of them is free, account-free, ad-free and Arabic-first at once (benchmark §2).

| Bet | Why Muied can win | Items | Owner role | Acceptance criteria | Success metric | Depends on | 🚨 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **B1 · Private vault, free forever** | Medisafe is now paid in KSA; MyTherapy shows ads; both need accounts | M-52 encrypt DB + attachments; M-09 promise in listing; M-34 export as the exit | Eng + Owner | DB unreadable without the key (test with a pulled file); one-time migration with rollback copy; export still works | 0 data-loss reports; "privacy" in ≥ 20% of positive reviews | M-34, M-13 | 🚨 migration |
| **B2 · Arabic-first + Hijri** | Ada has no Arabic; nobody in the set shows Hijri; Arabic-aware search already exists | M-49 Hijri option; Gulf-dialect emergency list (M-18); full ARB (M-54); Arabic store listing (M-44) | Eng + Design | Hijri beside Gregorian on appointments and records (Umm al-Qura); dialect list reviewed | ≥ 70% of installs from ar-SA; Arabic reviews ≥ 4.5★ | M-54 | |
| **B3 · Offline emergency card** | Apple Medical ID is iOS-only and US-centric; Sehhaty needs a login | M-36 emergency card image + Android Emergency info steps + per-country numbers; M-14 shortcut; next-dose/SOS home-screen widget (parked candidate) | Eng + Design | Card image readable at arm's length; works with no network and lock on; numbers switch by country | Time from locked phone to card ≤ 5 s in sessions | IP-3, M-14 | |

If capacity remains: M-55 caregiver status share, M-57 Doctor.AI streaming, M-59 refill tracking (🚨 schema).

## Owner decisions blocking the plan

| 🚨 Decision | Blocks | Default if no answer |
| --- | --- | --- |
| Fix GitHub billing | M-01, M-32, M-33, M-51 | Verify locally, log in `05-changelog.md` |
| IzzyOnDroid: skip, or ask first (its policy rejects LLM integrations and AI-written code) | M-11 | Skip; GitHub Releases + Obtainium + F-Droid (`docs/distribution.md`) |
| Upload keystore kept safe | IP-3, M-33 | No release build |
| Publish policy and terms under owner's name | M-04, M-17, M-23 | No store submission |
| Approve Auto Backup off, delete-all, restore, DB encryption | M-02, M-39, M-34, M-52 | Hold these items |
| Store-visible names («مُعِدّ», «المساعد») | M-05, M-21 | Keep "Muied" / "Doctor.AI" |
| Contact named team members; find a clinician reviewer | M-30, M-18 | Keep names; list unreviewed |
