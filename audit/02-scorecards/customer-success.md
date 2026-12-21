# Customer success scorecard (in-app help and feedback loop)

## Why this matters here

In this category the top support issue is "my reminder didn't fire" (rank 1 in `../01-competitive-benchmark.md` §4). On Android that is often caused by the phone, not the app: notification permission, exact-alarm permission, or battery optimisation. **ASSUMPTION**: OEM battery savers kill scheduled alarms. *Check: test on a Samsung and a Xiaomi device with the app swiped away.* A local-first app with no account and no server also can't look up a user's problem. The app has to diagnose itself and let the user send a report.

Competitor support failures users call out: Medisafe "Contact support" leads nowhere (App Store US review 2026-01-30); "support nonexistent … reached out for months" (2026-03-02); MyTherapy "no matter what I do" (2025-09-14).

## Current state (evidence)

| Item | Present? | Evidence |
| --- | --- | --- |
| Help or FAQ screen | ❌ | No help route in `app/router.dart:79-111` |
| Contact or feedback | ❌ | No `mailto:` or feedback in `features/more/` |
| Reminder diagnostics | ⚠️ | The permission result is returned (`reminders/reminders_sync.dart:80-87`) but not shown to the user. A missing exact-alarm permission silently falls back to inexact (`core/notifications/notification_service.dart:154,179-181`). |
| Battery-optimisation guidance | ❌ | Nothing in `lib/` |
| What's new / changelog | ❌ | — |
| About | ✅ | Purpose, privacy, credit, version (`features/more/about_page.dart:7-55`) |
| Error messages | ✅ partly | Doctor.AI has friendly errors (`doctor_ai/doctor_ai_strings.dart:72-87`); SOS call failure shows a snackbar (`sos/sos_page.dart:26-29`) |
| Delete all my data | ❌ | Nothing in `lib/`. Users can only uninstall. |

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Reminder health check | 2 | Apple: Critical Alerts option; Medisafe help centre | `notification_service.dart:117-130,154`; result unused | 🔴 Users can't see why reminders fail, and inexact alarms can be minutes late without notice | Settings → "Reminder check": notifications ✓/✗, exact alarms ✓/✗, battery unrestricted ✓/✗, next scheduled alarm time, and a "Send test reminder" button. Each ✗ links to the system setting. | M | 5 |
| In-app help | 1 | Medisafe help centre, MyTherapy knowledge base | None | 🟠 No answers to "how do I…" | A Help page with 8 Arabic and English FAQs: reminders not firing, backup, sharing a PDF, app lock, Doctor.AI setup, deleting data, emergency numbers, privacy | S | 4 |
| Feedback channel | 1 | Leaders reply to store reviews | None | 🟠 No way to hear from users before they leave a 1★ review | "Send feedback" opens email or a GitHub issue prefilled with app version, Android version and device model. No health data; the user sees the text before sending. | S | 4 |
| Feedback loop | 1 | — | No store presence | 🟡 No triage process | Weekly: read Play reviews and feedback emails, tag them against the themes in §4 of the benchmark, reply within 72 h, and log fixes in a "What's new" sheet shown once after each update | S | 3 |
| Data control | 3 | Medisafe: export and delete account | No delete or export | 🟠 Users leaving have no clean exit; privacy expectations for health apps (ASSUMPTION: PDPL in KSA expects deletion; see the Trust agent) | "Delete all my data" (DB + attachments + keys) with confirmation; export first (product.md) | S | 4 |
| Onboarding support | 5 | — | 3-step onboarding (`features/onboarding/onboarding_strings.dart:14-24`) | 🟡 No empty-state tips after onboarding (ASSUMPTION; check with the Design agent) | One-time tips on the first visit to Records and Reminders | S | 2 |
| Version identity | 4 | — | Hard-coded `'1.0.0'` (`about_page.dart:7`) vs `pubspec.yaml:19` | 🟡 Support reports will cite the wrong version | Read the version at runtime | S | 2 |
