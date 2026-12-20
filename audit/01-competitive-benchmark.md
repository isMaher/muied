# 01 · Competitive benchmark (Research & Growth)

Date: 2026-12-20. Muied evidence is `file:line` on branch `audit`. Competitor facts carry a URL. Anything not confirmed from a source is marked **ASSUMPTION**, with how to check it.

## Method and sources

- **Store data.** Google Play pages fetched 2026-12-20 (`hl=en_US&gl=US`) and App Store data from the public iTunes Search API (`https://itunes.apple.com/search?term=<app>&country=<us|sa>&entity=software`).
- **Review themes.** The 150 most recent App Store reviews per app, taken from Apple's public RSS feed (`https://itunes.apple.com/<cc>/rss/customerreviews/page=<1..3>/id=<id>/sortby=mostrecent/json`): US for Medisafe, MyTherapy and Ada, SA for Sehhaty. I tagged the 1–3★ reviews with keyword rules. One review can hit several themes, so the counts point in a direction but are not precise. The raw tally is in the pain-points table below.
- **Apple Health.** It is built into iOS, so it has no store rating and no reviews. Its facts come from Apple support pages.

## 1. Teardowns

### Medisafe: the category leader in medication reminders

| Item | Finding | Source |
| --- | --- | --- |
| Positioning | "Award-winning pill reminder … ranked #1 by pharmacists". Its "JITI" engine personalises nudges. | [Play listing](https://play.google.com/store/apps/details?id=com.medisafe.android.client) |
| Features | Reminders, drug-interaction checker (**US and English only**), Medfriend caregiver alerts, refill reminders, appointments, complex and as-needed schedules, logbook reports, vitals (BP, glucose, weight), Wear OS, time-zone handling | Play listing |
| Caregiver | A Medfriend is alerted about 1 h after an unconfirmed dose. The alert does not name the drug, and the Medfriend can view but not edit. | [Medisafe help: Medfriends](https://help-center.medisafe.com/en/articles/8395236-all-about-medfriends) |
| Pricing | Premium is $4.99/mo or $39.99/yr. **Outside the US it is now fully paid**: a 14-day trial, then the app locks. Data export is still allowed. | [Price](https://help-center.medisafe.com/en/articles/8102603-how-much-does-medisafe-premium-cost), [Paid outside US](https://help-center.medisafe.com/en/articles/13052285-medisafe-is-now-a-fully-paid-app-for-users-outside-the-u-s) |
| Onboarding | Needs an account, plus a goals questionnaire. Several 1★ reviews say they were stuck on "What do you hope to achieve" (Jan 2026). | App Store RSS (US), reviews dated 2026-01-11 and 2026-01-23 |
| Rating | Play 4.5★, 250K reviews, 5M+ downloads. App Store US 4.71★ (101,729 ratings); SA 4.68★ (4,340). | Play listing; iTunes Search API |
| Store labels | Play shows "Contains ads" and "In-app purchases". | Play listing |
| Recent reviews | Of the 150 most recent US reviews, 102 are 1–3★, a sharp drop from the 4.71 average. Themes: paywall (26), reminders unreliable or nagging (29), crashes after updates (27), history limited to about 30 days (several), "For You" clutter (7), Apple Watch broken (8). | App Store RSS |
| Release cadence | Last update Play 2026-11-26, iOS v9.53.1 on 2026-12-02. **ASSUMPTION**: roughly monthly releases, judging by the high version number. *Check: the App Store version history.* | Play listing; iTunes API |

### Apple Health (Health Records + Medications + Medical ID): best-in-class records and design

| Item | Finding | Source |
| --- | --- | --- |
| Positioning | Built into iOS, free, encrypted on the device | [Apple Health Records](https://apple.com/healthcare/health-records/) |
| Medications | Log each dose as taken or skipped. A follow-up reminder comes 30 min after an unlogged dose, with optional Critical Alerts. Interaction check is **US only**. Works on Apple Watch. | [Apple support 105064](https://support.apple.com/en-ca/105064), [iPhone guide](https://support.apple.com/en-bw/guide/iphone/iph811670c81/ios) |
| Health Records | FHIR R4 import from providers in the **US, UK and Canada only**: allergies, conditions, immunisations, labs, medications, procedures, vitals | [Tech spec](https://support.apple.com/guide/healthregister/apd12d144779/web) |
| Medical ID | Shown on the lock screen and shared during emergency calls (US or US+Canada, depending on the page). Emergency contacts are alerted by Emergency SOS. | [Apple support 105072](https://support.apple.com/105072) |
| Pricing | Free, bundled with the device | — |
| Rating, reviews | Not applicable (built-in app). One Medisafe reviewer: "you can get the same features with the built-in Apple Health app for free" (2026-10-26). | App Store RSS (Medisafe) |
| Cadence | Ships with yearly iOS releases. **ASSUMPTION**: no separate update schedule. | — |
| Gap for our users | Health Records import does not cover Saudi providers. iOS only. | Tech spec |

### MyTherapy: free, broad reminder app

| Item | Finding | Source |
| --- | --- | --- |
| Positioning | "Personal health companion and customizable pill reminder" | [Play listing](https://play.google.com/store/apps/details?id=eu.smartpatient.mytherapy) |
| Features | Reminders, pill counter and refill alerts, injection-site tracking, measurements (weight, BP, SpO₂, glucose), symptom, pain and mood diary, monthly reports, streaks, family profiles | Play listing |
| Report sharing | The health report needs an account and arrives by email | [MyTherapy help](https://mytherapy.uservoice.com/knowledgebase/articles/1166284-how-do-i-send-my-health-report) |
| Pricing | Free to install, with ads and in-app purchases. One reviewer pays "$25 a year for no ads" and still sees ads (2026-01-27). | Play listing; App Store RSS |
| Languages | 32 App Store languages, Arabic included | iTunes API (`languageCodesISO2A`) |
| Rating | Play 4.5★, 244K reviews, 5M+. App Store US 4.77★ (8,612); SA 4.70★ (1,344). | Play; iTunes API |
| Recent reviews | 41 of 150 are 1–3★. Themes: reminders don't arrive or come late (20), ads (10), "encouragement" notifications pushed users to turn all notifications off, crashes after updates. | App Store RSS |
| Cadence | Last update 2026-12-17 (Play and iOS v4.20.3) | Play; iTunes API |

### Sehhaty (صحتي): the Saudi national platform and the local user's baseline

| Item | Finding | Source |
| --- | --- | --- |
| Positioning | The Ministry of Health's "National Population Health Platform", with over 24M users. It merged Mawid, Tetamman and others. | [Play listing](https://play.google.com/store/apps/details?id=com.lean.sehhaty) |
| Features | MoH appointments (in person and virtual), teleconsultations, sick-leave and medical reports, Health Wallet, e-prescriptions, vitals and steps, child and women's health | Play listing; [MoH page](https://www.moh.gov.sa/en/eservices/sehhaty/pages/default.aspx) |
| Medication reminders | A MoH guide shows current and scheduled medications. **ASSUMPTION**: no user-set dose reminders with a "taken" log. *Check: install, add a prescription, look for alerts.* | [MoH guide PDF](https://www.moh.gov.sa/en/eServices/cards/Documents/Medicines-Prescriptions-EN.pdf) |
| Pricing | Free (government) | Play listing |
| Rating | Play 4.7★, 1.48M reviews, 10M+. App Store SA 4.60★ (2,017,477 ratings), Arabic and English. | Play; iTunes API |
| Recent reviews | 38 of 150 are 1–3★ (2026-11-23 to 12-18). Themes: no appointment slots (17), hard or slow login through Nafath and SMS, including "harder than a banking app" for elderly parents (8), hangs and crashes (8), "lacks medical reports and lab results" (1). | App Store RSS (SA) |
| Cadence | Last update Play 2026-11-19; iOS v3.42.0 on 2026-12-06 | Play; iTunes API |
| Gap for our users | Holds only MoH data. Reviewers say private-hospital records and lab results are missing, which is exactly the "several hospitals" job Muied targets. | App Store RSS review 2026-12-08, 2026-12-15 |

### Ada Health: the leader in AI symptom assessment

| Item | Finding | Source |
| --- | --- | --- |
| Positioning | "Your health portal". Symptom assessment through Ada Assess, a CE-marked medical device (CE 0123). The app itself is not a medical device. | [Play listing](https://play.google.com/store/apps/details?id=com.ada.app) |
| Features | Guided Q&A assessment, possible causes, care-level advice, saved reports to share with a doctor, assessments for relatives | Play listing |
| Languages | 7 (EN, DE, FR, PT, ES, Swahili, Romanian). **No Arabic.** | Play listing |
| Pricing | Free | Play listing |
| Rating | Play 4.6★, 340K reviews, 10M+. App Store US 4.79★ (11,347). | Play; iTunes API |
| Recent reviews | 25 of 150 are 1–3★. Themes: generic or wrong answers, "I told it a diagnosis was ruled out, it gave me that exact diagnosis"; it ignores known history, "I wish there was a way to save what you had been treated for"; dislike of the move to generative AI; login and profile blockers. | App Store RSS (US) |
| Cadence | Last update Play 2026-10-13; iOS v4.4.7 on 2026-10-28 | Play; iTunes API |

## 2. Feature-parity matrix

✅ full · ⚠️ partial or limited · ❌ absent · ? not verified (ASSUMPTION; check by installing the app)

| # | Feature | Muied (evidence) | Medisafe | Apple Health | MyTherapy | Sehhaty | Ada |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Medication reminders (local notifications) | ✅ `core/notifications/notification_service.dart:144-184` | ✅ | ✅ | ✅ | ? | ❌ |
| 2 | Mark "Taken" from the notification | ⚠️ Android only. iOS gets no action category (`notification_service.dart:168-177`). | ✅ | ✅ | ⚠️ reviewer says this was removed | ? | ❌ |
| 3 | Skip or snooze a dose | ❌ only a `taken` action (`notification_service.dart:31`) | ✅ | ✅ taken or skipped | ⚠️ reviewer: "can't skip" | ? | ❌ |
| 4 | Follow-up alert if unconfirmed | ❌ | ✅ (reviewers find it too frequent) | ✅ after 30 min | ? | ? | ❌ |
| 5 | Flexible schedules (every N days, weekdays, taper, as-needed) | ❌ daily times only (`core/db/tables.dart:74`, `core/notifications/schedule.dart:26-46`) | ✅ | ✅ ASSUMPTION | ✅ as-needed | ? | ❌ |
| 6 | Reminders keep firing without opening the app | ⚠️ alarms set only 7 days ahead (`schedule.dart:26`), refreshed only at cold start (`main.dart:13`) and on form save (`medicine_form_page.dart:113`) | ✅ | ✅ | ✅ | ? | — |
| 7 | Dose history or adherence log | ⚠️ stored (`tables.dart:85-96`), but the UI shows today only (`reminders_page.dart:88`, `reminders_providers.dart:24`) | ⚠️ reviewers: about 30 days only | ✅ | ✅ monthly reports | ❌ | ❌ |
| 8 | Refill or stock reminders | ❌ no quantity column (`tables.dart:69-83`) | ✅ | ❌ ASSUMPTION | ✅ | ❌ | ❌ |
| 9 | Caregiver or family missed-dose alert | ❌ | ✅ Medfriend | ⚠️ health sharing, ASSUMPTION | ⚠️ family profiles | ? | ⚠️ assessments for relatives |
| 10 | Drug-interaction check | ❌ | ⚠️ US and English only | ⚠️ US only | ❌ ASSUMPTION | ❌ ASSUMPTION | ❌ |
| 11 | Appointment reminders | ✅ before the visit and the day before (`schedule.dart:49-59`) | ✅ | ❌ | ? | ✅ (MoH bookings) | ❌ |
| 12 | User-entered medical records with photos and PDFs | ✅ (`tables.dart:42-67`; camera at `records/data/attachment_picker.dart:56`) | ❌ | ⚠️ imported, not user files (ASSUMPTION) | ⚠️ journal | ⚠️ MoH documents only | ⚠️ assessment reports |
| 13 | Provider record import (FHIR or national) | ❌ (spec non-goal) | ❌ | ✅ US, UK, CA only | ❌ | ✅ MoH only | ❌ |
| 14 | Export or share as PDF | ⚠️ profile, medicines and records as text; no attachments, no adherence (`share/pdf_builder.dart:106-115`) | ✅ logbook | ⚠️ share with provider (US) | ⚠️ needs an account, sent by email | ? | ✅ |
| 15 | Emergency card on the lock screen | ⚠️ in-app SOS page shows blood type, allergies and medicines (`sos/sos_page.dart:33-49`); nothing on the lock screen | ❌ | ✅ Medical ID | ❌ | ? | ❌ |
| 16 | One-tap local emergency dial | ⚠️ SOS page dials (`sos_page.dart:22-30`), but the Doctor.AI "Call 997" button only opens SOS (`doctor_ai/doctor_ai_page.dart:510-511`) | ❌ | ✅ Emergency SOS | ❌ | ? | ❌ |
| 17 | AI health chat or symptom check | ⚠️ needs the user's own OpenRouter account and key (`doctor_ai/doctor_ai_strings.dart:46-54`, `ai_config.dart:24-27`) | ❌ | ❌ | ❌ | ⚠️ human teleconsults | ✅ CE-marked |
| 18 | Emergency-symptom guard in AI chat | ✅ keyword detector (`doctor_ai/emergency_detector.dart:12`) and SOS banner | — | — | — | — | ✅ care-level advice |
| 19 | Vitals tracking (BP, glucose, weight over time) | ❌ height and weight are single profile fields (`tables.dart:28-29`) | ✅ | ✅ | ✅ | ✅ | ❌ |
| 20 | Symptom or mood diary | ❌ | ⚠️ | ✅ ASSUMPTION | ✅ | ❌ | ✅ |
| 21 | Arabic UI with full RTL | ✅ (`lib/l10n/app_localizations_ar.dart`) | ✅ AR listed on iOS | ✅ ASSUMPTION | ✅ | ✅ | ❌ |
| 22 | Arabic-aware search (hamza, tashkeel, ta marbuta) | ✅ (`records/search_normalize.dart:1-20`) | ? | ? | ? | ? | — |
| 23 | Hijri dates | ❌ (no Hijri code in `lib/`) | ? | ? | ? | ? | ? |
| 24 | No account; works offline | ✅ (spec non-goal; no network except Doctor.AI) | ❌ account | ✅ | ⚠️ reports need an account | ❌ Nafath login | ❌ login |
| 25 | Backup, restore and phone migration | ❌ no backup or export code | ✅ cloud | ✅ iCloud | ⚠️ reviewers: "never syncs between devices" | ✅ server | ✅ |
| 26 | App lock (biometric or passcode) | ✅ (`core/lock/lock_gate.dart:46-50`) | ? | ✅ device level | ? | ✅ login | ? |
| 27 | Home-screen widget | ❌ (no widget package in `pubspec.yaml`) | ? | ✅ ASSUMPTION | ? | ? | ❌ |
| 28 | Watch app | ❌ | ✅ Wear OS (reviewers report Apple Watch crashes) | ✅ | ? | ? | ❌ |
| 29 | Core features free | ✅ $0 | ❌ paid outside US | ✅ | ⚠️ ads | ✅ | ✅ |
| 30 | No ads, no third-party tracking | ✅ (no analytics or ads SDK in `pubspec.yaml:30-58`) | ⚠️ "Contains ads"; sponsored "For You" tab (reviews) | ✅ | ❌ ads | ✅ ASSUMPTION | ? |

**What the matrix shows.** Muied is ahead on **private records with attachments, account-free and ad-free use, Arabic-aware search, and the Saudi SOS**. None of the five combines all four. It is behind on the **reliability and depth of the reminder loop** (rows 2–8) and on **data safety** (row 25). Those are the things users of this category punish hardest (section 4).

## 3. What makes the leaders win

1. **Reminders users can trust.** Loud and persistent, with take, skip and snooze, follow-ups, and history. When the reminders slip, ratings fall: Medisafe's recent US reviews are mostly 1–3★, while its lifetime average is 4.71.
2. **Zero-effort logging.** Act on the notification or the watch without opening the app (Apple, Medisafe).
3. **The caregiver loop.** Medisafe's Medfriend is its stickiest feature. Medisafe itself reports that users with a Medfriend are 59% more likely to stay at 90 days ([Medisafe](https://medisafe.com/education-resources/the-impact-of-medisafes-medfriend-caregiver-feature-on-adherence); company figure).
4. **Something to show the doctor.** Logbooks, monthly reports and assessment PDFs turn private tracking into a reason to come back before each visit.
5. **Data that already exists.** Apple imports FHIR records; Sehhaty already holds MoH data. The user doesn't type it.
6. **Trust signals.** Ada leads with CE marking and medical quality; Apple with on-device encryption.
7. **A free core.** The backlash against Medisafe's paywall (26 of 102 recent low reviews) and MyTherapy's ads (10 of 41) shows users treat basic reminders as something that should be free.

## 4. Top user pain points in the category

Score = recent-review mentions (sum across apps, from the method above) × severity (1–5, where 5 means a missed dose or lost data). Severity is my judgement.

| Rank | Pain point | Mentions (app: count) | Severity | Score | Muied exposure |
| --- | --- | --- | --- | --- | --- |
| 1 | Reminders don't fire, fire late or fire wrong | Medisafe 29, MyTherapy 20, Ada 1 = 50 | 5 | 250 | 🔴 High. Alarms stop after 7 days unless the app is cold-started (`schedule.dart:26`, `main.dart:13`). No battery-optimisation guidance. |
| 2 | Crashes or freezes after an update | Medisafe 27, Sehhaty 8, MyTherapy 4, Ada 2 = 41 | 4 | 164 | 🟠 Unknown. No crash reporting; CI has never run green (kickoff). |
| 3 | Paywall on core features, or locked out of own data | Medisafe 26, MyTherapy 3, Ada 1 = 30 | 5 | 150 | 🟢 Free, local data. Turn this into a stated promise. |
| 4 | History limits or data loss (30-day cap, phone switch, "lost all my progress") | Medisafe 23, MyTherapy 4, Ada 1 = 28 | 4 | 112 | 🔴 High. No backup: losing the phone loses everything. History not shown. |
| 5 | Hard or broken login | Sehhaty 8, Medisafe 4, Ada 2, MyTherapy 1 = 15 | 4 | 60 | 🟢 No account. Keep the optional lock simple. |
| 6 | Ads or clutter in a medical tool | MyTherapy 10, Medisafe 7, Ada 1 = 18 | 3 | 54 | 🟢 None. Keep it that way. |
| 7 | Schedule can't express real regimens (taper, every other day, as-needed, hourly) | Medisafe 5, MyTherapy 2 = 7 | 4 | 28 | 🔴 Daily times only |
| 8 | AI answers are generic or ignore my history | Ada 8 = 8 | 3 | 24 | 🟠 Doctor.AI sends no context (`doctor_ai_strings.dart:55-57`: "Your records are not sent"). An opt-in "use my profile" would answer this. |
| 9 | Nagging notifications (re-reminds after taken, "encouragement" spam, review prompts) | Medisafe 8, MyTherapy 2 = 10 | 2 | 20 | 🟡 None yet. Watch for it when adding follow-ups and a rating prompt. |
| 10 | Multi-device sync or migration | Medisafe 5, MyTherapy 2, Ada 1 = 8 | 2 | 16 | 🟠 Local-first by design. Needs export and import. |

Sehhaty's biggest theme, no appointment slots (17), is outside Muied's scope.

## 5. Best-in-class bar per perspective

| Perspective | The bar (who sets it) | Muied today |
| --- | --- | --- |
| Product | Closed reminder loop: schedule → alert → take, skip or snooze → follow-up → history → report → caregiver (Medisafe, Apple) | The loop stops at "taken" and shows today only |
| UX | Logging without opening the app; first reminder set within 60 s of install; one primary action per screen (Apple Medications) | Permissions asked at launch before onboarding (`main.dart:13`, `reminders_sync.dart:83`) |
| UI | Clear dose states with large pill visuals. Medisafe reviewers ask for bigger icons and more contrast (2026-04-27, 2026-08-08). | See the Design agent's scorecards |
| Accessibility | Dynamic type, screen reader, loud persistent or critical alerts for older users (Apple Critical Alerts) | See the Design agent; no persistent-alarm option |
| Localization | Full Arabic UI, localized notifications, Arabic store listing, Hijri option (Sehhaty for Arabic; MyTherapy 32 languages) | Notification text follows the device locale, not the app's (`reminders_sync.dart:63-67`); launcher name is Latin only (`AndroidManifest.xml:6`) |
| Performance | Cold start < 2 s, no ANRs; Medisafe is punished for slow opens (reviews 2026-11-07, 2026-07-28) | No measurement yet (Quality agent) |
| Security | On-device encryption at rest, biometric lock (Apple) | Biometric lock ✅; database encryption: see the Trust agent |
| Privacy | No account, no ads, no trackers, a clear AI data notice (Apple; Ada's medical quality page) | Strong, but README says Doctor.AI uses Ollama and that nothing leaves the device by default, while the code defaults to OpenRouter (`ai_config.dart:5-6`) |
| QA | Reminder delivery tested across OEMs, Doze and reboot. The top complaint in the category is a reminder that never fired. | Unit tests for scheduling exist; no device matrix; CI never green |
| Ops | Crash and ANR monitoring, staged rollouts, fast hotfixes (all leaders release at least monthly) | No crash reporting; not in any store |
| Growth | Caregiver invites and doctor-facing reports as organic loops (Medfriend, Ada reports) | The PDF footer "Created with Muied" (`share/share_strings.dart:53`) has no link or QR |
| ASO | Keyword-led title ("Pill & Med Reminder"), localized screenshots, 4.5★+ (Medisafe, MyTherapy) | No listing; app label "Muied" only; pubspec description is "A new Flutter project." (`pubspec.yaml:2`) |
