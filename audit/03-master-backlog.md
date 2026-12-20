# 03 · Master backlog (CEO / CPO / CTO synthesis)

Date: 2026-12-20. Inputs: `00-kickoff.md`, `01-competitive-benchmark.md`, all 21 files in `02-scorecards/`, and the baseline in `05-changelog.md`. Owner defaults applied: no monetization, local-first, Play Saudi Arabia, $25 Play fee accepted only on approval, CI blocked by GitHub billing.

🚨 = needs the owner's approval (destructive, migration, auth, legal text, removing a feature, or visible in the store).

## 0. In progress (local branches, not re-planned)

These close the largest findings. They are not scored below. Each merges into `audit` with a `05-changelog.md` entry.

| ID | Branch | Scope | Closes findings from |
| --- | --- | --- | --- |
| IP-1 | `fix/reminders-engine` | 7-day horizon replaced by daily repeating notifications + resync on resume; notification ID collisions; resync race; timezone fallback; notification tap routing (warm + cold start); permission asked in context; notification text in the app locale | product, cto, backend, qa Q1/Q3/Q7, mobile, architecture, ux, l10n, performance P1/P2 |
| IP-2 | `fix/emergency-doctor-ai` | "Call 997" dials; emergency detector uses Arabic normalization + self-harm variant; API key only sent to https OpenRouter; drop the `reasoning` fallback, history cap, timeout; truthful privacy copy; lab-result starter reworded | cto, ux, content, legal L2/L4/L5, security S6, backend, qa Q10 |
| IP-3 | `fix/platform-lock-crash` | INTERNET permission in the main manifest; iOS usage strings; release signing from `key.properties`; `.ref/` in `.gitignore`; Emergency button on the lock screen; relock grace period; app-switcher privacy overlay; local crash log + export | security S4/S7/S8/S10, devops D2/D6, mobile, ux, cto |
| IP-4 | `fix/time-and-doses` | `nowProvider`; Undo and Skip dose in the app; one time format; one digit policy and plurals | architecture, qa Q2/Q9, mobile, ux, l10n, content |
| IP-5 | `fix/records-pdf-contrast` | contrast tokens (danger, success, dark band); 48dp SOS pill; RTL chevron; PDF attachments open; image `cacheWidth` + photo size cap; friendly errors; orphan attachment cleanup; PDF built off the UI isolate + date and "entered by the patient" note | accessibility, ui, l10n, mobile, performance P4/P5, backend, qa Q5, content |

**Check on merge (may be partly covered):** README still claims Ollama default (IP-2 copy); `canScheduleExactNotifications` read once per resync and diff instead of `cancelAll` (IP-1); hard-coded `Colors.white` remaining after IP-5; save try/catch on the medicine and appointment forms (IP-5 covers records).

## 1. Cross-review

### 1a. Conflicts between scorecards, resolved

| # | Conflict | Sides | Decision | Rationale |
| --- | --- | --- | --- | --- |
| X1 | Backup off for privacy vs. backup/restore demand | security S2 (`allowBackup=false`) vs. product, cto, user-research (data loss is the #4 pain point) | Turn Auto Backup off now (M-02); ship encrypted export/restore (M-34) before the production rollout | There are no users yet, so nothing is lost today; plaintext health data in Google Drive is worse than an explicit encrypted file the user controls. |
| X2 | `FLAG_SECURE` vs. screenshots | security S4 vs. aso (8 store screenshots), users who screenshot their card | `FLAG_SECURE` only while the app lock is on (M-24); store shots taken with the lock off; the emergency card gets its own image export (M-36) | Users who turn the lock on asked for privacy; everyone else keeps screenshots. |
| X3 | Arabic-Indic vs. Western digits | localization (Latin, matches intl and phone numbers) vs. content (proposes "بعد ساعتين و١٣ دقيقة") and the current hand conversion | One digit policy through one formatter, default Western digits (IP-4); an Arabic-Indic setting can come later | Mixing systems on one card is the actual bug; Latin matches `intl` `ar`, dose units and phone numbers. |
| X4 | Repeating notifications vs. adherence follow-ups and "stop reminding once taken" | backend/cto (daily repeats) vs. product (follow-up after 30 min), user-research #4 (don't nag after taken) | Daily repeats are the base alarm (IP-1). Follow-up (M-47) is a one-off scheduled per due slot and cancelled on Taken or Skip, at most one | Reliability beats precision; a repeat can't be skipped for one day, so the follow-up carries the per-dose logic. |
| X5 | Crash reporting vs. local-first | devops D6 step 2 (opt-in Sentry) vs. spec non-goal "no tracking", README "no tracking" | Local crash log + user-initiated export only (IP-3, M-16). No Sentry until after Play vitals prove insufficient, and then off by default with 🚨 approval | Play Console vitals give crash rates with no SDK; the privacy promise is a differentiator. |
| X6 | Emergency access vs. app lock | ux/user-research (SOS without unlocking, launcher shortcut) vs. security (lock protects data) | Lock-screen Emergency shows a read-only SOS + card (IP-3); shortcut goes to that screen (M-14) | Same model as Apple Medical ID: blood type, allergies and medicines are meant for responders. |
| X7 | Medicine names on the lock screen | security S9 (hide) vs. product "zero-effort logging" | Hide names only when the app lock is on (M-24); Taken from the notification stays allowed | Users who did not turn on the lock chose convenience; marking a dose is low risk. |
| X8 | Emergency detector: word boundaries vs. recall | legal L5 ("stroke" in "strokes" is a false positive) vs. qa (flags "chest pain last year" on purpose) | Prefer recall; word boundaries only for short English words (IP-2); clinician sign-off on the list (M-18) | A missed emergency costs more than an extra banner. |
| X9 | Keyless Doctor.AI vs. $0 and abuse | product (evaluate a keyless free proxy) vs. monetization (no shared key in the app) | Keep bring-your-own key or own Ollama; no shared key | A shipped key is a cost and abuse risk the owner cannot carry at $0. |
| X10 | Doctor.AI "use my profile" vs. cross-border transfer | benchmark/product (Ada users want context) vs. legal L3 (sensitive data abroad) | Parked until the consent sheet (M-23) exists and the owner approves; never names or IDs | Sends more health data abroad; needs consent first. |
| X11 | Caregiver alert by SMS vs. Play policy | product (SMS to the emergency contact) vs. Play SMS-permission policy, privacy | User-initiated share sheet only (M-55); no SMS permission | Keeps the app out of Play's restricted-permission review. |
| X12 | Usage counters vs. "no tracking" | growth (`usage_counters`) vs. privacy copy | Not scheduled. Use Play Console retention + the on-device "Your week" card (M-38); revisit only after launch | Avoids weakening the privacy claim for numbers Play already gives. |
| X13 | Backup reminder as a notification vs. "doses and appointments only" | growth (monthly backup reminder) vs. growth's own anti-spam rule, MyTherapy's "encouragement" backlash | Home card, not a notification (in M-34) | Notifications stay reserved for doses and appointments. |
| X14 | SQLCipher now vs. data-loss risk | security S1 (🔴) vs. cto (decide; rely on file-based encryption meanwhile) | Encrypt in Sprint 4 (M-52), after export/restore exists as the escape hatch | Keystore resets can make an encrypted DB unreadable; a backup must exist first. Android FBE covers a locked, non-rooted phone meanwhile. |
| X15 | Permission at launch vs. reliable exact alarms | ux, mobile, growth vs. reminder reliability | Ask when the first reminder is saved (IP-1); exact-alarm state shown in the reminder health check (M-27) | Higher grant rate; inexact fallback already exists and is now visible. |

### 1b. Findings contradicted or disproved by another team

| Finding | Said by | Contradicted by | Verdict |
| --- | --- | --- | --- |
| Doctor.AI works once a key is set | benchmark row 17, product, user-research | security S7: main manifest has no INTERNET permission, so release builds likely cannot reach any provider | Security is right; Doctor.AI is likely broken in every release build. Fixed in IP-3. |
| "Resync on boot" is missing | product row 1 (fix list) | mobile: boot receiver and `MY_PACKAGE_REPLACED` are declared | Partly disproved: reboot keeps scheduled alarms, but never extends the 7-day horizon. IP-1 fixes the horizon. |
| Test suite is about 124 cases | qa (grep count) | `05-changelog.md` baseline: 194 tests ran, 192 passed, 2 failed (one 10-minute hang) | Baseline wins. The suite is not green, which no scorecard reported. Added as M-03. |
| "All your data stays on this device" | About, onboarding, README | legal L2, content: OpenRouter default sends typed text abroad | Claim false; IP-2 corrects copy. |
| README: Doctor.AI defaults to Ollama / off when empty | README | product, legal: code defaults to OpenRouter (`ai_config.dart:5-6`) | Code wins; README to be fixed (check IP-2). |
| Clock is already injectable | qa (clock providers exist, tests don't call `DateTime.now()`) | architecture, mobile: `now` read once per provider, never ticks; 5 widgets call `DateTime.now()` | Both true; testable but stale. IP-4 adds `nowProvider`. |
| Notification ID fix | backend (`1_000_000_000 + id*100`) vs. qa (`medicineId*1000`) | – | Backend's disjoint int32 ranges chosen in IP-1. |
| Performance overall 7/10 | performance | mobile, cto: PDF and full-size decode on UI isolate, startup permission dialogs | Score stands for the start path; the UI-isolate costs are in IP-1 and IP-5. |
| "drift runs off the UI isolate" was an ASSUMPTION | cto, backend | performance confirms drift_flutter 0.3.1 default | Confirmed. Backend's second-connection risk (SQLITE_BUSY, stale streams) stays open as M-26. |

## 2. Backlog (deduplicated, sorted by RICE)

RICE = Reach (1–10, share of users touched) × Impact (0.25/0.5/1/2/3) × Confidence ÷ Effort (person-days). 59 items, in-progress work excluded. RICE favors cheap items; the roadmap orders by risk (🔴 data and safety first), so a 🔴 with a modest score such as M-34 is still early.

Sprint key: S0 stabilize · S1 quick wins · S2–S3 parity · S4 differentiation.

| ID | Item | Sources | Sev | R | I | C | E (pd) | RICE | Quick win | Owner approval | Sprint |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-01 | Fix GitHub billing so CI runs | devops D1, kickoff | 🔴 | 10 | 2 | 100% | 0.25 | 80.0 | ✅ | 🚨 owner account/billing | S0 |
| M-02 | Turn off Android Auto Backup (`allowBackup=false` + `dataExtractionRules`) | security S2, cto, legal L6 | 🔴 | 10 | 2 | 90% | 0.5 | 36.0 | ✅ | 🚨 removes silent restore | S0 |
| M-03 | Make the test suite green: fix the About-credit hang in `shell_test.dart` and the 2nd failure | 05-changelog baseline, qa | 🔴 | 10 | 1 | 90% | 0.5 | 18.0 | ✅ |  | S0 |
| M-04 | Privacy policy (AR/EN) on GitHub Pages, linked from About, onboarding and Doctor.AI | legal L1, aso, market | 🔴 | 10 | 2 | 90% | 1 | 18.0 | ✅ | 🚨 legal text, published under owner's name | S0 |
| M-05 | Arabic launcher name «مُعِدّ» (`values-ar`, `InfoPlist.strings`) | aso | 🟠 | 9 | 1 | 90% | 0.5 | 16.2 | ✅ | 🚨 store-visible name | S1 |
| M-06 | Phone numbers wrapped in LTR isolates on SOS and contacts | localization | 🟠 | 5 | 1 | 80% | 0.25 | 16.0 | ✅ |  | S1 |
| M-07 | Prefill the first dose time (next full hour) on a new medicine | ux | 🟡 | 8 | 0.5 | 90% | 0.25 | 14.4 | ✅ |  | S1 |
| M-08 | Emergency card shows «غير معروفة»/Unknown instead of "?" for blood type | content | 🟡 | 4 | 1 | 90% | 0.25 | 14.4 | ✅ |  | S1 |
| M-09 | Positioning line + "Free. No ads. No account." promise (README, onboarding, About) and a no-ads/no-paywall rule in CONTRIBUTING | market, monetization | 🟠 | 10 | 1 | 70% | 0.5 | 14.0 | ✅ | 🚨 public promise | S1 |
| M-10 | Staged-rollout runbook + migration rules (additive for one release, copy DB file before `onUpgrade`) | devops D8 | 🟠 | 10 | 1 | 70% | 0.5 | 14.0 | ✅ |  | S0 |
| M-11 | Play Console account + App content (Data safety, Health apps, 18+ audience, rating) + internal → closed test | market, growth, devops, legal L8, aso | 🔴 | 10 | 3 | 80% | 2 | 12.0 |  | 🚨 $25 fee, store-visible | S2 |
| M-12 | Unsaved-changes guard (`PopScope` + discard dialog) on record, medicine and appointment forms | ux | 🟠 | 6 | 1 | 80% | 0.5 | 9.6 | ✅ |  | S1 |
| M-13 | drift schema snapshots (`make-migrations`) + `validateDatabaseSchema()` in debug, before any schema v3 | backend, qa Q4 | 🟠 | 10 | 1 | 90% | 1 | 9.0 | ✅ |  | S0 |
| M-14 | Android "SOS" launcher shortcut → lock screen Emergency / SOS | user-research | 🟠 | 6 | 1 | 70% | 0.5 | 8.4 | ✅ |  | S1 |
| M-15 | Home rows open their item; add-sheet uses `push` so Back returns Home | ux | 🟠 | 9 | 0.5 | 90% | 0.5 | 8.1 | ✅ |  | S1 |
| M-16 | Feedback: "Send feedback" (prefilled version/device, no health data, optional crash log) | customer-success | 🟠 | 5 | 1 | 80% | 0.5 | 8.0 | ✅ |  | S1 |
| M-17 | Terms of Use (AR/EN) with intended-use statement ("not a medical device, not for diagnosis"), linked at the checkbox | legal L7, L4 | 🟠 | 10 | 1 | 80% | 1 | 8.0 | ✅ | 🚨 legal text | S0 |
| M-18 | Clinician / native-speaker sign-off on the Arabic emergency phrase list | localization, backend, legal L5 | 🟠 | 3 | 2 | 60% | 0.5 | 7.2 | ✅ | 🚨 owner finds the reviewer | S1 |
| M-19 | Load settings before `runApp` + error screen in `MouidApp` (no blank start) | architecture, performance P3 | 🟡 | 10 | 0.5 | 70% | 0.5 | 7.0 | ✅ |  | S1 |
| M-20 | Onboarding ends on "Add your first medicine" | growth, ux | 🟠 | 9 | 1 | 70% | 1 | 6.3 | ✅ |  | S1 |
| M-21 | Arabic tab label «المساعد» (Doctor.AI as subtitle) | localization, aso, legal L4 | 🟡 | 10 | 0.25 | 60% | 0.25 | 6.0 | ✅ | 🚨 feature name | S1 |
| M-22 | Search: clear ✕ with controller, "Clear filters" clears the query, 250 ms debounce, SQL prefilter | ux, performance P6 | 🟡 | 6 | 0.5 | 90% | 0.5 | 5.4 | ✅ |  | S1 |
| M-23 | Doctor.AI one-time consent sheet (who, country, retention, "don't type IDs"), withdraw in Settings | legal L3 | 🟠 | 3 | 2 | 80% | 1 | 4.8 | ✅ | 🚨 consent wording | S1 |
| M-24 | Lock-on privacy: `FLAG_SECURE` + private lock-screen notification text when the app lock is on | security S4, S9 | 🟡 | 3 | 1 | 80% | 0.5 | 4.8 | ✅ |  | S1 |
| M-25 | Purge `cache/share/` and picker temp copies on start | security S3 | 🟡 | 6 | 0.5 | 80% | 0.5 | 4.8 | ✅ |  | S1 |
| M-26 | Shared DB connection across isolates so a notification "Taken" shows at once (+ test) | backend, qa plan #5 | 🟠 | 8 | 1 | 60% | 1 | 4.8 |  |  | S0 |
| M-27 | Reminder health check in Settings: permissions, exact alarms, battery optimisation, next alarm, "Send test reminder", scheduled-vs-fired warning | customer-success, devops D7/D9 | 🔴 | 9 | 2 | 80% | 3 | 4.8 |  |  | S2 |
| M-28 | Notification Snooze action + iOS action category (Taken/Snooze) | product, ux, mobile, benchmark #2-3 | 🟠 | 9 | 2 | 80% | 3 | 4.8 |  |  | S2 |
| M-29 | Device reliability matrix + `integration_test` smoke (Doze, reboot, Samsung/Xiaomi, timezone, DST) | qa, customer-success | 🔴 | 10 | 2 | 70% | 3 | 4.7 |  |  | S0 |
| M-30 | About hygiene: version read at runtime, real pubspec description, OFL licences page, "not affiliated with" line, named people's consent | aso, customer-success, legal L9/L10 | 🟡 | 10 | 0.25 | 90% | 0.5 | 4.5 | ✅ | 🚨 names of real people | S1 |
| M-31 | Lock robustness: fallback when biometrics/passcode removed; check enrolment before enabling; lock as overlay so forms survive the camera | security S5, mobile | 🟠 | 3 | 2 | 70% | 1 | 4.2 | ✅ | 🚨 auth behaviour | S1 |
| M-32 | CI hardening: permissions, concurrency, timeout, format, debug build, coverage, OSV; grep checks for `Colors.white`, `DateTime.now()`, `core`→`features` imports | devops D5, qa Q9, ui, architecture | 🟠 | 10 | 0.5 | 80% | 1 | 4.0 | ✅ |  | S1 |
| M-33 | Release workflow: tag → signed AAB, version from tag, obfuscate + keep symbols → internal track | devops D3/D4/D10 | 🟠 | 10 | 1 | 80% | 2 | 4.0 |  |  | S2 |
| M-34 | Encrypted export + restore (DB via `VACUUM INTO` + attachments + manifest, passphrase) + monthly "Back up now" Home card | product, cto, backend, monetization, legal L6, growth, user-research | 🔴 | 10 | 3 | 80% | 6 | 4.0 |  | 🚨 restore overwrites data; backup file format | S2 |
| M-35 | Copy pass: 30-term glossary, Arabic grammar, plain error text (no "endpoint"/"API key"), single greeting, editable Doctor.AI starters | content | 🟡 | 9 | 0.5 | 80% | 1 | 3.6 | ✅ |  | S1 |
| M-36 | Emergency card image (save to gallery / lock-screen wallpaper) + steps for Android Emergency information and iOS Medical ID; emergency numbers per country (Saudi default) | product, ux, market, legal L5 | 🟠 | 6 | 2 | 60% | 2 | 3.6 |  |  | S4 |
| M-37 | a11y quick pass: 48dp hit areas everywhere (`materialTapTargetSize.padded`) + 3:1 form-field borders | accessibility | 🟠 | 8 | 0.5 | 80% | 1 | 3.2 | ✅ |  | S1 |
| M-38 | Adherence history 7/30/90 days with % per medicine + on-device "Your week" card | product, growth, user-research | 🟠 | 8 | 2 | 80% | 4 | 3.2 |  |  | S2 |
| M-39 | "Delete all my data" with typed confirmation | legal L6, customer-success | 🟠 | 5 | 1 | 90% | 1.5 | 3.0 |  | 🚨 destructive | S2 |
| M-40 | 5 moderated user sessions (script in user-research.md), 2 aged 60+ | user-research | 🟠 | 10 | 1 | 80% | 3 | 2.7 |  |  | S2 |
| M-41 | Settings IA: one Settings row (or section deep links); Share from Records header and record detail | ux | 🟡 | 7 | 0.5 | 70% | 1 | 2.4 | ✅ |  | S2 |
| M-42 | In-app Help / FAQ (8 questions, AR/EN) | customer-success | 🟠 | 7 | 1 | 70% | 2 | 2.4 |  |  | S2 |
| M-43 | In-app review prompt (once after 7th dose or 1st PDF share; max 1 per 90 days; never after SOS/missed dose) | aso | 🟡 | 8 | 0.5 | 60% | 1 | 2.4 |  | 🚨 store-visible | S3 |
| M-44 | Play listing: AR/EN title, short and full description, 8 screenshots per language with demo data, feature graphic | aso | 🟠 | 10 | 1 | 70% | 3 | 2.3 |  | 🚨 store-visible | S3 |
| M-45 | Screen-reader pass: tooltips, `selected` on choice rows, chip remove labels, SOS tile names, live regions, no double speech | accessibility | 🟠 | 2 | 2 | 80% | 1.5 | 2.1 |  |  | S2 |
| M-46 | Cleanup: dead code (`AppSettings.ai*`, placeholder page, unused SQL search), one next-dose rule, one icon map and back button, drop NotoSans (2 MB) and `cupertino_icons`, timezone `latest_10y` | architecture, ui, cto, performance P8, mobile | 🟡 | 10 | 0.25 | 85% | 1 | 2.1 | ✅ |  | S1 |
| M-47 | One follow-up alert 30 min after an unconfirmed dose (once, never repeated) | product | 🟡 | 9 | 1 | 60% | 3 | 1.8 |  |  | S3 |
| M-48 | Flexible schedules: every N days, weekdays, every N hours, as needed | product, ux, user-research | 🟠 | 6 | 2 | 70% | 6 | 1.4 |  | 🚨 schema v3 migration | S3 |
| M-49 | Hijri date option (Umm al-Qura) for appointments and records | localization, market | 🟡 | 6 | 1 | 60% | 3 | 1.2 |  |  | S4 |
| M-50 | Text scaling to 200%: min heights instead of fixed, 2-line labels, content-sized SOS tiles | accessibility | 🟠 | 5 | 1 | 70% | 3 | 1.2 |  |  | S3 |
| M-51 | RTL golden tests: 6 screens × ar/en × light/dark | qa Q6 | 🟡 | 10 | 0.5 | 70% | 3 | 1.2 |  |  | S3 |
| M-52 | Encrypt DB (SQLite3MultipleCiphers) and attachments, key in secure storage, with rollback copy | security S1/S3, cto | 🟠 | 10 | 1 | 70% | 6 | 1.2 |  | 🚨 encryption migration; key loss = data loss | S4 |
| M-53 | PDF: optional attachment images, adherence table, store QR in the footer | product, growth | 🟡 | 5 | 1 | 70% | 3 | 1.2 |  |  | S3 |
| M-54 | Strings into ARB with ICU plurals and an untranslated-messages check | localization, architecture, content | 🟠 | 10 | 1 | 80% | 8 | 1.0 |  |  | S3 |
| M-55 | Caregiver "share today's status" through the share sheet (no SMS permission) | product, user-research | 🟡 | 4 | 1 | 50% | 2 | 1.0 |  |  | S4 |
| M-56 | Layering: `core` stops importing `features`; `more_kit` → `ui/kit`; one `profileProvider`; import-rule test | architecture | 🟡 | 10 | 0.25 | 80% | 2 | 1.0 |  |  | S3 |
| M-57 | Doctor.AI streaming (SSE), cancel on leave, retry once, `AiConfigNotifier` → `AsyncNotifier` | backend, mobile | 🟡 | 3 | 1 | 80% | 3 | 0.8 |  |  | S4 |
| M-58 | Design-system migration to `lib/ui` (MuiedScaffold frames, one button set, GestureDetector → buttons) | ui, accessibility | 🟠 | 10 | 1 | 80% | 10 | 0.8 |  |  | S3 |
| M-59 | Refill tracking: pills left, decrement on Taken, alert at N days | product | 🟡 | 5 | 1 | 60% | 4 | 0.8 |  | 🚨 schema v3 migration | S4 |

Parked (not scored): opt-in Doctor.AI profile context (X10), opt-in Sentry (X5), usage counters (X12), family profiles on one device, Wear OS, home-screen widget (bet B3 candidate), persistent "alarm until acknowledged".

## 3. App Health Score

Scale 0–100. Each perspective score is the scorecard overall ×10 (or the mean of its area scores where no overall was given). "After IP" estimates the score once the five in-progress branches merge. Target = end of Sprint 3 plus the bets.

**Weighting (sums to 100):** reminder reliability and data safety decide whether a medication app is trusted, so Mobile, Data/backend and Product carry the most weight; Security and Privacy follow because this is health data; Growth and Customer success weigh least because there are no users yet.

| Perspective | Weight | Source | Now | After IP | Target |
| --- | --- | --- | --- | --- | --- |
| Product (CPO + market + user research + monetization) | 12 | mean 3.3 / 4.6 / 3.2 / 6.6 | 44 | 52 | 75 |
| UX | 8 | ux 5.5 | 55 | 62 | 80 |
| UI | 4 | ui 5 | 50 | 55 | 80 |
| Accessibility | 6 | accessibility 4.5 | 45 | 55 | 80 |
| Content | 4 | content 6 | 60 | 68 | 85 |
| Localization | 6 | localization 5 | 50 | 58 | 85 |
| Architecture | 5 | architecture 6, cto 6 | 60 | 63 | 80 |
| Mobile | 10 | mobile 5 | 50 | 68 | 85 |
| Data/backend | 10 | backend 5 | 50 | 62 | 80 |
| Performance | 4 | performance 7 | 70 | 74 | 85 |
| Security | 8 | security 4 | 40 | 55 | 80 |
| Privacy/legal | 8 | legal-privacy 3 | 30 | 42 | 85 |
| QA | 6 | qa 6 (suite not green) | 60 | 66 | 80 |
| DevOps | 4 | devops 3 | 30 | 40 | 75 |
| Growth/ASO | 3 | growth 2.9, aso 1.7 | 23 | 23 | 65 |
| Customer success | 2 | customer-success 2.4 | 24 | 30 | 70 |
| **Weighted total** | **100** | | **47** | **57** | **80** |

Biggest gaps to target (weight × gap): Privacy/legal (policy, terms, consent), Mobile and Data/backend (export/restore, reminder health check, device matrix), Product (history, snooze, schedules), Security (Auto Backup, DB encryption).
