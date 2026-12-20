# Muied (مُعِدّ) remake: design

## Why

Muied ("Digital Patient Assistant") was our CSC496/497 graduation project at King Saud University (2023). The original
code is gone, so this is a fresh build from the Part 1 report and the team chat. It should be a clean public
portfolio piece, and a base Issam can later adapt as a charity project (for example in Syria).

The original problem: patients who see several hospitals forget their history, which leads to repeated or wrong
diagnoses. Muied keeps the patient's own medical history in one place, reminds them of medicines and appointments,
and lets them show it to any doctor.

## Goals

- Keep all of a patient's records (visits, labs, prescriptions, imaging, vaccines) with date, hospital, doctor,
  notes and attached photos or PDFs. Search and filter them.
- Medicine reminders with real local notifications and a "Taken" action.
- Appointment reminders with a notification before the visit.
- Share with a doctor: export chosen records plus the profile as one PDF.
- Profile and emergency card: blood type, allergies, chronic conditions, current medicines, emergency contact.
- SOS page with Saudi emergency numbers (997 ambulance, 998 civil defense, 999 police, 911 unified), tap to call.
- Doctor.AI: a health Q&A chat on a free, open model.
- Arabic and English with full RTL, light and dark themes, large readable type.

## Non-goals

- No accounts, no cloud sync, no backend. Data stays on the device.
- No doctor-side portal, no hospital integration (Sehhaty / Wasfaty) in this version.
- No diagnosis. Doctor.AI never replaces a doctor.

## Anti-goals

- Sending health data to any third party without the user choosing to.
- A reminder that silently does not fire.
- Doctor.AI giving confident advice in an emergency instead of pointing to SOS.

## Approaches considered

1. **Local-first, no login (chosen).** Data in an on-device database, optional fingerprint/PIN lock. Private, works
   offline, nothing to host, runs on an emulator straight away.
2. Accounts plus cloud (Firebase/Supabase) like the original. Multi-device, but needs a hosted backend, sends health
   data off the device, and slows the build.

## Decisions

- Flutter 3.47.7 pinned with FVM, Dart 3.13. Android first (emulator), iOS second.
- State: Riverpod 3 (Notifier/AsyncNotifier). Routing: go_router with a bottom navigation shell
  (Home, Records, Reminders, Doctor.AI, More).
- Storage: drift (SQLite). Attachments copied into the app documents folder; the DB stores relative paths.
- Notifications: flutter_local_notifications with exact scheduled alarms and timezone support; re-scheduled on
  boot and on app start.
- Lock: local_auth (fingerprint/face) with a device-credential fallback; off by default.
- PDF export: the `pdf` package, shared through the system share sheet.
- Doctor.AI: talks to an OpenAI-compatible chat endpoint (Ollama by default, `http://10.0.2.2:11434` from the
  Android emulator) with a free open model (`medgemma` or `qwen2.5`). Endpoint and model are set in Settings. A fixed
  system prompt keeps it to health topics, tells it to say it is not a doctor, and to send emergencies to SOS. The app
  also checks the user's message for emergency words (chest pain, can't breathe, ألم في الصدر …) and shows an SOS
  banner before any answer. Nothing is sent until the user sets an endpoint.
- First run: short onboarding with the age 18+ and terms checkbox from the original requirements, then profile setup.
- Credit line in About: originally built by Khalid AlDawood, Abdulelah Bahattab, Abdullah Alhejaily, Anas Alzahrani
  and Issam Rashwan, supervised by Prof. Abdelmonim Artoli.

## Data model

- Profile: name, birth date, sex, blood type, height cm, weight kg, allergies, chronic conditions, emergency contact.
- Record: id, type (visit, lab, prescription, imaging, vaccine, other), title (the original "record name"), date,
  specialty, doctor, hospital, notes, and "more details": complaint, investigations, diagnosis, medication;
  created/updated.
- Attachment: id, recordId, file path, mime type, original name.
- Medicine: id, optional recordId (the record that prescribed it), name, dose, form, times of day (list), start date,
  optional end date, remarks, active.
- DoseLog: medicineId, scheduled time, taken at (nullable).
- Appointment: id, optional recordId, title, date-time, hospital, doctor, notes, remind-before minutes (default 60, also day before).

## Mapping to the original requirements

FR1-3 (account, login, logout) become the optional lock and onboarding. FR4-7 records CRUD plus filter. FR8-10
reminders CRUD. FR11 notifications. NFR "ease of use" drives the design; NFR "Flutter" kept; NFR "online 24/7"
replaced by offline-first.

## Left to the builder

Visual details, icons, empty states and copy, within: thin buttons, weight 600 for emphasis, no decorative glow,
one primary action per screen, a teal/blue medical palette close to the original logo.

## From the original CSC496 report (final Part 1, report 15411)

- Name: "Muied" (en), «مُعِدّ» (ar), Muied is the latest spelling (poster and 20 Mar 2023 slides); the Arabic is from the team screen designs. The report calls it
  "Digital Patient Assistant".
- ERD: patient (name, birth, height, weight, blood, gender, diseases), account (username, email, password),
  record (rName, d.speciality, doctor, hospital, date, complaint, invest, diagnosis, medication, note),
  medicine (name, dose, freq, sDate, eDate, remarks), with record 1..n medicine ("prescribe") and record 1..n
  appointment. The remake keeps all of these except the account, which is replaced by the device lock.
- Home (Figure 17): a "My records" card and a "My reminders" card, each with "show all" and an empty state ("add
  your first record / reminder"), plus one add button that opens "new record" and "new reminder".
- Record form (Figure 22): Record name*, Specialty, Doctor name, Hospital, Date, Notes, "add more details", and
  Cancel / Remind / Save. Remind starts a medicine reminder linked to the record.
- Reminder form: one "New reminder" with a type dropdown (medicine / appointment), name, time & date, medicine
  name, frequency, dose.
- Reminder cards show a countdown: "2h 13m left", "3 times left", "in 2 days".
- Profile (Figure 19): name, email, birth date, height, weight, blood type, gender, in two-column rows.
- Palette: teal header (#2F7F8F range) with a light-blue accent (#4FB6D2); logo is a document with a paperclip.
