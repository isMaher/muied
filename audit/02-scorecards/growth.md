# Growth and analytics scorecard (Growth/Analytics)

Constraint: local-first, no account, no tracking (spec non-goals; README "Privacy"). The app has no analytics SDK today (`pubspec.yaml:30-58`). Every measure below either uses store-side data the app does not collect, or stays on the device and leaves only when the user shares it.

## North Star

**Weekly adherent patients: installs that confirmed at least one dose or added at least one record in the last 7 days.** It captures the two core jobs (J1 reminders, J3 records).

It can't be measured centrally without tracking. Proxy: Play Console **"Active devices"** and **retention** (store-side, no SDK). Inside the app, a local "Your week" counter: doses taken out of doses due, and records added. Users see it, and it never leaves the device.

## Funnel (with where each number comes from)

| Step | Metric | Source (no tracking) | Target (ASSUMPTION; set after the first 100 installs) |
| --- | --- | --- | --- |
| Listing view → install | Store conversion | Play Console acquisition report | ≥ 30% |
| Install → onboarding done | Completion | Local flag, shown in an opt-in feedback form | ≥ 85% |
| Onboarding → first medicine or record | Activation | Local counter | ≥ 60% |
| First reminder → confirmed | Loop working | `DoseLogs.takenAt` (`core/db/tables.dart:85-96`) | ≥ 70% of doses |
| D7 / D30 retained | Retention | Play Console retained installers | D30 ≥ 25% |
| Share PDF | Doctor value and loop | Local counter | ≥ 1 per 10 active users a month |
| Uninstall | Churn | Play Console | < 40% in 30 days |

## Privacy-respecting event plan

Events are written to a local `usage_counters` table: counts only, no content, no IDs. The data appears in Settings → "Usage on this device". It is sent only if the user taps "Send feedback" and ticks "include anonymous counts" (ASSUMPTION: the owner accepts this; it is opt-in and shown before sending).

| Event | Counted as | Why |
| --- | --- | --- |
| `onboarding_completed` | Flag and date | Activation |
| `permission_notifications` | granted / denied | Explains reminder failures |
| `medicine_added`, `appointment_added`, `record_added`, `attachment_added` | Count | Core use |
| `dose_taken` (`via`: notification / app), `dose_missed` | Count per week | North Star; loop health |
| `pdf_shared` | Count | Doctor loop |
| `sos_opened`, `sos_dialed` | Count | Safety feature use |
| `ai_configured`, `ai_message_sent` | Count | Decide whether Doctor.AI is worth keeping |
| `backup_exported` | Last date | Data-safety nudges |

Never logged: medicine names, record text, AI prompts, timestamps finer than a day.

## A/B candidates (Play Store listing experiments are free and need no SDK)

1. Short description: privacy-led ("بلا حساب ولا إعلانات") vs. job-led ("تذكير الدواء وملفك الطبي").
2. Icon: current document mark vs. document + pill.
3. First screenshot: the Home "next dose" card vs. the record vault.
4. In-app, before/after without randomisation: permission at launch vs. on first medicine, compared by grant rate in moderated tests and opt-in counts.

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Measurement | 1 | Leaders run full product analytics | No analytics; not in a store | 🔴 No number exists to steer by | Publish to Play (internal/closed test) to unlock Play Console vitals and retention; add local `usage_counters` | M | 5 |
| Activation | 4 | First reminder within 60 s of install | Permissions at launch (`main.dart:13`); onboarding has 3 steps plus the profile (`features/onboarding/onboarding_strings.dart:14-24`) | 🟠 The prompt comes before the value | Move the permission ask; finish onboarding on an "Add your first medicine" step | S | 4 |
| Retention loop | 3 | Medisafe streaks and reports; MyTherapy streaks | No history or weekly summary (`reminders/reminders_page.dart:88`) | 🔴 Nothing brings the user back except alarms, and alarms stop after 7 days (`core/notifications/schedule.dart:26`) | Fix reliability; add a weekly "Your week" card on Home (on-device) | M | 5 |
| Referral loop (doctor) | 3 | Ada reports shared with doctors | PDF footer "Created with Muied" (`share/share_strings.dart:53`), no link | 🟠 Every shared PDF is a missed install | Add a store link and a QR in the PDF footer (after the store listing exists) | S | 3 |
| Referral loop (family) | 2 | Medisafe Medfriend invites | None | 🟡 Caregivers are natural recruiters | "Share Muied with family" in More; later, caregiver share (product.md) | S | 2 |
| Re-engagement without spam | 6 | Avoid MyTherapy's "encouragement" notifications, which made a user turn all notifications off (review 2026-12-12) | No marketing notifications in code | 🟢 Keep it that way | Rule: notifications only for doses, appointments, and at most one monthly backup reminder | S | 3 |
| Data-safety nudge | 1 | Cloud apps don't need one | No backup (product.md) | 🟠 Local-first needs a nudge, or users lose data | A monthly "Back up now" card on Home once backup exists | S | 4 |
