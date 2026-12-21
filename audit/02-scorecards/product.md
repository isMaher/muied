# Product scorecard (CPO)

Competitor facts and URLs are in `../01-competitive-benchmark.md`. Muied evidence is `file:line`.

## Jobs to be done

| # | When I… | I want to… | So that… | Muied today |
| --- | --- | --- | --- | --- |
| J1 | take daily medicines | be reminded reliably and log each dose in one tap | I don't miss or double a dose | ⚠️ reminders run out after 7 days; "Taken" only on Android |
| J2 | see a new doctor or hospital | show my history, medicines and allergies in one document | they don't repeat tests or misdiagnose | ⚠️ PDF exists; no attachments or adherence |
| J3 | come home with a paper report or lab result | photograph it and file it under the right visit | I can find it later | ✅ records, camera, Arabic-aware search |
| J4 | face an emergency (me or a parent) | reach 997 and show my blood type and allergies fast | responders act correctly | ⚠️ SOS page in the app only; the Doctor.AI "Call 997" button does not dial |
| J5 | look after a parent's medicines | know when they missed a dose | I can step in | ❌ |
| J6 | have a health question at night | get a safe first answer in Arabic | I know whether to go to the ER | ⚠️ works only after the user creates an OpenRouter key |
| J7 | change or lose my phone | keep my history | years of records aren't gone | ❌ no backup |

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Reminder reliability | 3 | Apple Medications, Medisafe: alarms persist with no app open | `core/notifications/schedule.dart:26` (`days = 7`); resync only at cold start `main.dart:13` and form save `reminders/medicine_form_page.dart:113`, `appointment_form_page.dart:150,172` | 🔴 Doses stop silently if the app isn't cold-started for 7 days. This breaks the spec's anti-goal "a reminder that silently does not fire". It is also the #1 complaint across the category. | Resync on app resume, on boot and package replace, and from a daily background job; or use repeating daily notifications (`matchDateTimeComponents: time`). Add a test for "day 8 with no app open". | M | 5 |
| Data safety | 2 | Apple (iCloud), Medisafe (account): data survives a lost phone | No backup or export code under `lib/`; data lives in drift (`core/db/database.dart`) plus the files folder | 🔴 A lost phone or uninstall wipes all records. Category users rate data loss severely (rank 4 pain point). | "Export backup" to one encrypted file (DB + attachments, passphrase) through the share sheet; "Restore from file" in onboarding and Settings | M | 5 |
| Dose actions | 4 | Apple: taken or skipped plus a 30-min follow-up; Medisafe: snooze | Only `takenActionId` (`notification_service.dart:31,168-175`); iOS `DarwinNotificationDetails()` has no category (`:177`) | 🟠 No skip, no snooze, no follow-up. "Taken" is missing on iOS. | Add Skip and Snooze 10 min actions; register an iOS category; one follow-up after 30 min if unconfirmed (one, not repeated; Medisafe is criticised for nagging) | M | 4 |
| Adherence history | 3 | MyTherapy monthly report; Apple history | Logs are stored (`core/db/tables.dart:85-96`), but the UI is today only (`reminders/reminders_page.dart:88`, `reminders_providers.dart:24`) | 🟠 Data is collected but never shown. Medisafe users complain about a 30-day history cap, so unlimited local history is an easy win. | Add a 7/30/90-day history with adherence % per medicine; add it as an optional PDF section | M | 4 |
| Schedule model | 3 | Medisafe: complex, as-needed and taper schedules | Only `timesOfDay` plus start and end (`tables.dart:69-83`, `schedule.dart:26-46`) | 🟠 Cannot express every other day, weekly shots, specific weekdays or as-needed. Reviewers uninstall over this. | Add `everyNDays` and `weekdays` fields and an "as needed" type (logged, not alarmed) | M | 4 |
| Emergency | 6 | Apple Medical ID on the lock screen + Emergency SOS | SOS dials (`sos/sos_page.dart:22-30`) and shows the card (`:33-49`); the Doctor.AI banner "Call 997" just opens SOS (`doctor_ai/doctor_ai_page.dart:510-511`) | 🟠 The button says "Call 997" but doesn't call; the emergency card can't be reached from the lock screen | Make "Call 997" dial `tel:997`. Add an "Emergency card image" export (save to gallery or set as lock-screen wallpaper) with steps to copy it into Android Emergency information or iOS Medical ID. | S | 4 |
| Doctor.AI | 4 | Ada: free, no setup, CE-marked | `doctor_ai/doctor_ai_strings.dart:46-54` (OpenRouter account and key steps); `ai_config.dart:5-6,24-27` | 🟠 Most patients won't create an API key, so the feature is dead for them. README (Ollama default, "nothing leaves the device") contradicts the code (OpenRouter default). | Keep it opt-in. Fix the README now. Later: an opt-in "include my profile and medicines" toggle (answers Ada's "ignores my history" complaint); evaluate a keyless free proxy (owner decision, $0 limit). | S (docs) / L (keyless) | 3 |
| Share with doctor | 6 | Medisafe logbook; Ada report | `share/pdf_builder.dart:106-115`: record text only; no images, adherence or QR | 🟡 The doctor gets no lab images or adherence | Options to include attachment images and the adherence table; add the date range to the header | M | 3 |
| Refill and stock | 1 | MyTherapy pill counter and refill alert | No quantity column (`tables.dart:69-83`) | 🟡 Running out is a common cause of missed doses (ASSUMPTION; check with user interviews) | Optional "pills left" field, decremented on Taken; alert at N days left | M | 3 |
| Caregiver | 1 | Medisafe Medfriend | None | 🟡 Hard to do locally with no backend | Phase 2, $0 version: a "share today's status" text or WhatsApp message from the notification or Home; or SMS to the emergency contact after a missed dose with the user's explicit opt-in (ASSUMPTION: Android SMS permission is acceptable on Play; check the Play SMS policy). | L | 3 |

## Feature gaps, ordered

1. Reliable reminders past 7 days (🔴)
2. Backup and restore (🔴)
3. Skip, snooze, follow-up and the iOS action (🟠)
4. Adherence history (🟠)
5. Flexible schedules (🟠)
6. "Call 997" that dials, and a lock-screen card (🟠)
7. Doctor.AI honesty and setup (🟠)
8. PDF with attachments and adherence (🟡)
9. Refill tracking (🟡)
10. Caregiver share (🟡)

Out of scope by spec: cloud sync, Sehhaty and Wasfaty integration.
