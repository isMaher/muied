# User research scorecard (User Researcher)

There are no Muied users yet (kickoff, assumption A4). The personas are **proto-personas**, built from the spec and from competitor reviews; each is marked ASSUMPTION until 5 interviews confirm it. Review quotes come from Apple's public review RSS (method in `../01-competitive-benchmark.md`).

## Personas (ASSUMPTION; validate with 5 interviews each)

| Persona | Who | Goals | Frustrations (evidence) |
| --- | --- | --- | --- |
| **Abu Fahd, the chronic patient** | 58, diabetes and hypertension. Sees an MoH clinic and a private hospital. Arabic only. Average phone skills. | Never miss metformin; carry his history to each doctor | Sehhaty login is "harder than a banking app" (Sehhaty SA review 2026-12-13); Sehhaty lacks his private-hospital labs (review 2026-12-08) |
| **Nora, the caregiver daughter** | 32, manages her mother's 6 medicines and appointments | See that Mum took her doses; bring everything to appointments | Medisafe reviewer: "track my mom's medication … she has early dementia" (2026-02-09); reviewers ask for a multi-caregiver feature (2026-02-13) |
| **Khalid, the short-course user** | 26, antibiotics or a taper after surgery, privacy-minded | Finish the course on time; no account | "Every other day" didn't work (Medisafe, 2026-06-04); tapers get mixed up (2026-08-05) |
| **Um Ahmad, the displaced patient** (charity use case, spec) | Moved country, records on paper from several hospitals | Keep a portable file that works offline | No backup means a lost phone loses everything (code: no backup in `lib/`) |

## Key journeys and current friction

| Journey | Steps | Friction in Muied (evidence) |
| --- | --- | --- |
| First run → first reminder | Install → permissions → onboarding → profile → add medicine → first alarm | Permissions are requested at launch, before onboarding explains why (`main.dart:13` → `reminders/reminders_sync.dart:83`) |
| Daily dose | Alarm → Taken → next day | No Taken action on iOS (`core/notifications/notification_service.dart:177`); no snooze or skip; alarms stop after 7 days without a cold start (`schedule.dart:26`) |
| File a paper report | Camera → record → attach | Good: camera at `records/data/attachment_picker.dart:56`; search ignores tashkeel and hamza forms (`records/search_normalize.dart`) |
| Visit a new doctor | Share → pick records → PDF | No images or adherence in the PDF (`share/pdf_builder.dart:106-115`) |
| Emergency | Open app → (unlock) → More → SOS → dial | 3+ taps behind the app lock; Doctor.AI "Call 997" doesn't dial (`doctor_ai/doctor_ai_page.dart:510-511`) |
| Ask Doctor.AI | Open tab → set up → ask | Needs an OpenRouter account and API key (`doctor_ai/doctor_ai_strings.dart:46-54`) |

## Top 10 complaints and unmet needs (category, applied to Muied)

| # | Need | Source | Muied status |
| --- | --- | --- | --- |
| 1 | "Reminders don't arrive" | MyTherapy 20 of 41 low reviews; Medisafe 29 of 102 | 🔴 7-day horizon |
| 2 | Don't lock me out of my own data (paywall, account, lost phone) | Medisafe 26 paywall mentions; "lost all my progress" (2026-03-02) | 🔴 no backup |
| 3 | Show my full history, not 30 days | Medisafe reviews 2026-06-30, 2026-10-04 | 🟠 stored, not shown |
| 4 | Let me skip or snooze, and stop reminding once taken | Medisafe 2026-08-12, 2026-10-16; MyTherapy "can't skip" | 🟠 no skip or snooze |
| 5 | Real-world schedules (taper, every other day, as-needed, hourly) | Medisafe 2026-06-04, 2026-06-21; MyTherapy 2025-08-28 | 🟠 daily only |
| 6 | Let a family member see missed doses | Medisafe 2026-02-09, 2026-02-13; MyTherapy 2026-01-16 | 🟡 none |
| 7 | No ads or clutter in a medical tool | MyTherapy 10 ad mentions; Medisafe "For You" (2026-01-04) | 🟢 none |
| 8 | Simple sign-in for elderly parents | Sehhaty 2026-12-13 | 🟢 no account |
| 9 | AI that knows my conditions | Ada 2025-10-16, 2026-09-23 | 🟠 no opt-in context |
| 10 | Big, readable dose icons and loud alarms | Medisafe 2026-04-27, 2026-06-14 | ? see the Design agent; no "alarm until acknowledged" option |

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| User evidence | 1 | Leaders run in-app surveys and review mining at scale | No users or interviews (kickoff A4) | 🔴 Every persona is unvalidated | 5 moderated sessions (2 chronic patients, 2 caregivers, 1 young user) on an emulator build; script below | S | 5 |
| First-run comprehension | 5 | Apple asks for notification permission when you add the first medicine | `main.dart:13` asks at launch | 🟠 A cold permission prompt lowers the grant rate (ASSUMPTION; measure the grant rate in tests) | Ask for notification and exact-alarm permission when the first medicine is saved, with a one-line reason | S | 4 |
| Daily-dose journey | 3 | Apple: take or skip from the notification and watch | See journeys table | 🔴 Reliability and actions (product.md) | See product.md rows 1 and 3 | M | 5 |
| Caregiver persona fit | 2 | Medisafe Medfriend and dependents | No multi-profile or share | 🟠 The second-largest persona has no path | Phase 2: profiles per family member on one device, then a "share status" message | L | 3 |
| Emergency journey | 5 | Apple Medical ID: 0 taps from the lock screen | `features/more/more_page.dart:53` (SOS under More) | 🟠 Too deep in an emergency | Add an SOS entry on Home and a launcher shortcut (Android app shortcut "SOS") that opens SOS without the lock | S | 4 |
| Accessibility for older users | ? | Medisafe reviewers ask for bigger icons | Defer to the Design agent | 🟡 Unknown | Include 2 users aged 60+ in the sessions | S | 3 |

## Test script (5 sessions, 30 min each, Arabic)

1. "You just got this app from your son. Set it up." (Watch the permission prompt and onboarding.)
2. "Your doctor gave you metformin twice a day. Set a reminder." (Time on task; target under 60 s.)
3. "Here's a paper lab result. Save it." (Camera and record flow.)
4. "You're at a new clinic. Show the doctor your history." (Find Share.)
5. "Your father feels chest pain. Use the app." (Time to dial 997.)

Record: task success, time, errors, quotes. No recordings of health data; use a demo profile.
