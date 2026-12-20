# Muied UI/UX redesign brief

The first build used stock Material 3 widgets. This redesign replaces the look and the flows with a
designed system of our own. It keeps the identity of the original CSC496 prototype (teal header band with
a soft document pattern, a light sheet that overlaps it with a large top radius, a document-with-paperclip
mark) and modernizes it.

## Principles

1. One clear job per screen, one primary action, placed at the thumb (bottom), never in a tab row.
2. Calm and clinical, not cold: warm off-white surfaces, deep teal, one aqua accent, coral only for urgency.
3. Text first: clear hierarchy through size and weight, not boxes. Avoid boxy default cards: use soft
   surfaces, generous spacing, hairline dividers.
4. Arabic and English are equal: every screen is designed RTL-first and checked in both, light and dark.
5. The user's taste: small/thin buttons, semibold 600 for emphasis (never 700+ except the display title),
   no plus icons (use words such as "Add record"), no glow, neon or heavy shadows, no IDs, badges or tags
   unless they carry meaning.

## Tokens (lib/ui/tokens.dart)

- Color, light: background #F6F7F5, surface #FFFFFF, surfaceMuted #EEF2F1, ink #13282B, inkMuted #5B6B6E,
  line #DDE3E2, primary (teal) #1F6F7A, primaryDeep #164F57, accent (aqua, from the original) #4FB6D2,
  accentSoft #E3F3F7, success #2E8B57, warning #C98A1B, danger/SOS (coral red) #D9534F, dangerSoft #FBE9E8.
- Color, dark: background #0E1718, surface #152224, surfaceMuted #1B2B2D, ink #E8F0EF, inkMuted #9AABAD,
  line #26393B, primary #5FB3BE, accent #6CC7DE, danger #F07C78.
- Type: IBM Plex Sans Arabic for both scripts (it has Latin), bundled from google/fonts (OFL), weights 400,
  500, 600. Scale: display 32/40 600, title 22/28 600, headline 18/24 600, body 16/24 400, label 14/20 500,
  caption 12/16 500. Numbers use tabular figures.
- Spacing: 4, 8, 12, 16, 20, 24, 32, 40. Screen padding 20.
- Radius: 12 for controls and tiles, 20 for sheets and section surfaces, 28 for the hero sheet top.
- Elevation: none. Separation comes from surface color and 1px lines.
- Motion: 200 ms ease-out for state changes, 280 ms for sheets; respect reduce-motion.

## Components (lib/ui/)

- MuiedScaffold: a teal header band (with a faint document-line pattern drawn by CustomPainter, no images)
  and a content sheet that overlaps the band with a 28 radius. Variants: hero (tall band, used by Home) and
  compact (title row only, used by inner pages).
- SectionHeader: title plus an optional trailing text action ("Show all").
- Tiles: RecordTile, ReminderTile, InfoRow. Leading type glyph in a 40px soft-tinted circle, title 600,
  one-line secondary text, trailing meta (date or countdown).
- CountdownPill: small pill with tabular numbers ("2h 13m", "in 2 days", "3 left today").
- Buttons: PrimaryButton (filled, 44 high, radius 12), SecondaryButton (outlined hairline),
  TextAction. Full-width bottom action bar for forms (Cancel + Save; Save is primary).
- Fields: LabeledField with the label above, a soft filled input, and no floating label. Date, time and
  dropdown fields share the same look. Form sections are grouped with "More details" expanders.
- EmptyState: a line illustration (CustomPainter in the mark's style), one sentence, one action.
- BottomNav: a custom bar with 5 destinations (Home, Records, Reminders, Doctor.AI, More), icon plus label,
  and the active item marked by a teal pill behind the icon. No Material NavigationBar look.
- AddSheet: a bottom sheet with large labeled choices ("Add record", "Medicine reminder",
  "Appointment"). It replaces the FAB plus.
- SOS: a dedicated coral treatment. It is reachable from Home's header as a small "SOS" pill.

## Screens

- Onboarding: 3 calm steps (what Muied does / your data stays on this phone / terms + 18+). Mark at the top,
  progress dots, one primary button.
- Home (hero): greeting with the name and today's date; a "Next up" focus card (the next dose or
  appointment with a big countdown and a "Taken" action for doses); "My records" (latest 3) and
  "My reminders" sections with Show all; empty states per section; an "Add" action opening AddSheet.
- Records: search field at the top, type filter as a horizontal segmented row (not chips soup), grouped by
  month with sticky month headers, tiles. Detail page: a hero summary (title, date, specialty, doctor,
  hospital), sections for complaint, investigations, diagnosis, medication, notes, attachments as a
  thumbnail grid, and a bottom bar with Edit and Remind.
- Reminders: a segmented control (All / Medicines / Appointments), a "Today" timeline for doses (time on the
  start side, status on the end side: taken, due, missed), then upcoming appointments. Medicine and
  appointment forms use the shared fields.
- Doctor.AI: a chat with soft bubbles (the user's in teal, the assistant's on surfaceMuted), a small
  persistent disclaimer line under the header, suggested starter prompts when empty, a composer pinned to
  the bottom, and the SOS banner in the coral treatment. The setup card is shown when no endpoint is set.
- More: a profile summary card at the top (name, age, blood type, allergies count), then grouped lists:
  Health (Profile, Share with doctor), Safety (SOS, App lock), App (Language, Theme, Doctor.AI settings,
  About).
- Settings: a real page (language, theme, app lock toggle wired to LockService.canCheck, Doctor.AI
  endpoint and model), grouped lists.
- SOS: large coral tiles for 997, 998, 999, 911, the emergency contact, then a medical ID card (blood type,
  allergies, conditions, active medicines) readable at a glance.
- Share: a preview of what the PDF contains, toggles for sections, and a primary "Create PDF" action.

## App icon

The mark: a rounded document with two lines and a paperclip, in white on teal #1F6F7A. Generate the
launcher icons (Android adaptive + iOS) with flutter_launcher_icons from a PNG drawn in code or as SVG.

## Done means

Every screen is redesigned on the system, works in ar and en, in light and dark, at 360x690 without
overflow, and all tests pass (update tests whose finders depended on old widgets).
