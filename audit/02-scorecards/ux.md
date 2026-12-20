# 02 · UX scorecard (Design team)

**Overall: 5.5 / 10.** The core flows are short. Logging the next dose takes one tap from Home, and a record needs only a title. Emergency paths are weak: the "Call 997" button does not dial, the lock screen hides SOS, and dose logging has no undo, skip or snooze. Errors and loading show raw text or a blank screen.

Evidence is code only. `docs/screenshots/` holds just `.gitkeep`, so no screenshot was available. Every visual claim below comes from reading the code. *Check: run the app at 360x690 in ar/en, light/dark, and capture each screen into `docs/screenshots/`.*

## Taps to core value (counted from code)

| Job | Path | Taps | Leader |
| --- | --- | --- | --- |
| Log a dose (next one) | Home › Taken (`home_page.dart:76-81`) | 1 | Medisafe: 1, from the notification |
| Log another dose | Reminders tab › Taken (`reminders_page.dart:279-288`) | 2 | Medisafe: 1 (Take All) |
| Add a medicine | Home › Add › Medicine reminder › name › Add time › OK › Save (`home_page.dart:61`, `medicine_form_page.dart:29,241`) | 5 + typing | Medisafe: about 5, with presets |
| Add a record | Records › Add record › title › Save (`records_page.dart:26`, `record_form_page.dart:149`) | 2 + typing | Apple Health: imports, no typing |
| Share PDF | More › Share with a doctor › Create PDF › target (`more_page.dart:44`, `share_page.dart:58`) | 4 | Apple Health: Share from the record |
| Call 997 | Home SOS pill › 997 tile › dialer (`home_page.dart:48`, `sos_page.dart:26`) | 3 | iOS SOS: 1 from the lock screen |
| Call 997 from Doctor.AI | "Call 997" › SOS page › 997 › dialer (`doctor_ai_page.dart:511`) | 3 (label says 1) | Ada: a direct call |
| Call 997 with app lock on | Not possible before unlock (`lock_gate.dart:69-100`) | ∞ | Apple Medical ID: shown when locked |

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Emergency path | 3 | Apple Health: Medical ID and Emergency call open from the lock screen ("Show When Locked" is on by default) | `doctor_ai_page.dart:498-523`: "Call 997" and "Open SOS" both call `onOpen` (navigate only). `lock_gate.dart:69-100`: the lock screen has only "Unlock". | 🔴 "Call 997" opens a page instead of dialing. 🔴 With app lock on, 997 and the emergency card are unreachable. | Make "Call 997" launch `tel:997` through `uriLauncherProvider` (`sos_page.dart:13`). Add an "Emergency" button to the lock screen that opens a read-only SOS and emergency card. | S | 5 |
| Dose logging | 4 | Medisafe: Take, Skip and Snooze on the reminder; snooze length can be changed | `home_page.dart:461,519-522`: a local `_done` flag, no undo. `reminders_page.dart:279-288`: Taken only. Notification taps do not navigate (kickoff, known). | 🔴 A mistaken "Taken" cannot be undone. There is no "Skip" or "Snooze", so the adherence data cannot tell a skipped dose from a forgotten one. | Show an Undo snackbar after Taken. Add Skip (with a reason) and Snooze. Add Take and Snooze actions to the notification, and open the dose when the notification is tapped. | M | 5 |
| Error and loading states | 3 | Apple Health: inline error text with a retry | `records_page.dart:67-68`: blank while loading, raw `'$e'` on error. `record_detail_page.dart:164`: blank. `record_form_page.dart:124-146` and `medicine_form_page.dart:115-156`: no try/catch on save. | 🟠 A failed save leaves the form stuck with no message, and a database error shows a stack-trace string. | Add one shared `ErrorState` (message plus Try again) and a short skeleton. Wrap every save in try/catch with a snackbar, and confirm a save with "Saved". | M | 4 |
| Schedule model | 4 | Medisafe and MyTherapy: every N hours, chosen weekdays, as needed, refill alerts | `medicine_form_page.dart:29`: `_times` starts empty. Fixed times per day are the only pattern. | 🟡 Common schedules ("every 8 hours", "Mon/Thu", "as needed") cannot be entered. Every new medicine also costs 2 extra taps to add a time. | Prefill one time (the next full hour). Add frequency presets: daily, every N hours, weekdays, as needed. | M | 4 |
| Home actions | 6 | Medisafe: every list row opens the item | `home_page.dart:163-182`: reminder rows have no `onTap`. `home_page.dart:208`: the add sheet uses `context.go`, which switches tabs. `ui/add_sheet.dart:25` uses `push`. | 🟠 Rows that look tappable do nothing. After saving from Home, the user lands in Records or Reminders instead of back on Home. | Use `push` so Back returns to Home. Open the medicine or appointment on row tap. | S | 3 |
| Information architecture | 5 | Apple Health: Share is reached from the item being viewed | `more_page.dart:57-78`: App lock, Language, Theme and Doctor.AI settings all open `/more/settings`. Share sits only under More (`more_page.dart:41-45`). | 🟠 Four rows lead to the same page, so "Language" lands on a long mixed page. Share with a doctor, a core job, is two levels deep. | Merge the four rows into one "Settings" row, or deep-link to sections. Add "Share" to the Records header and to record detail. | S | 3 |
| Data safety in forms | 5 | iOS forms: a "Discard changes?" sheet | `PopScope`/`WillPop` has 0 hits in `lib/`. The record form has 9+ fields (`record_form_page.dart`). | 🟠 Back or a swipe silently drops a long record entry. | Add `PopScope` with a discard dialog when the form has unsaved changes. | S | 3 |
| Search | 6 | Apple Health: search clears with ✕ | `records_page.dart:73-79`: "Clear filters" shows when the query is not empty but clears only the types. `records_page.dart:113`: the search field has no controller. | 🟠 A dead end: the button does not clear the word that caused "No matching records". | Give the search field a controller and a clear ✕, and clear the query in the action. | S | 3 |
| Permission timing | 5 | MyTherapy: asks when the first reminder is set | `main.dart:13` › `reminders_sync.dart:83`: asks for notification and exact-alarm permission at launch (known). | 🟡 The user is asked before the app has shown any value, which lowers the grant rate. | Ask after the first medicine or appointment is saved, with a one-line reason. Show `permissionDenied` (`reminders_strings.dart:118`) inline on Reminders when the permission is denied. | S | 3 |
