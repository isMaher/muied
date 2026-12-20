# ASO scorecard (App Store Optimisation)

Target: Google Play, Saudi Arabia, Arabic first (kickoff, assumption A2). Character limits: Play title 30, short description 80, full description 4,000. **ASSUMPTION**: these are still Play's limits; check Play Console → Main store listing.

## Current state (evidence)

| Item | Value | Evidence |
| --- | --- | --- |
| Android launcher label | `Muied`, Latin, in every locale; there is no `values-ar` folder | `android/app/src/main/AndroidManifest.xml:6`; `android/app/src/main/res/` has only `values`, `values-night` |
| iOS display name | `Muied` | `ios/Runner/Info.plist:9-10` |
| Package description | "A new Flutter project." | `pubspec.yaml:2` |
| Version | `1.0.0+1`; About hard-codes `'1.0.0'` | `pubspec.yaml:19`; `features/more/about_page.dart:7` |
| Screenshots | README embeds 5 images, but `docs/screenshots/` is empty | `README.md:7-13`; `docs/screenshots/` |
| Store metadata folder | None (no `fastlane/metadata`) | repo root |
| Rating prompt | None (no `in_app_review`) | `pubspec.yaml:30-58` |

## Competitor listing patterns

- **Medisafe**: "Medisafe Pill & Med Reminder"; the description opens with "award-winning", then a feature list. 4.5★, 250K reviews ([Play](https://play.google.com/store/apps/details?id=com.medisafe.android.client)).
- **MyTherapy**: "Meds & Pill Reminder MyTherapy"; uses the keywords "pill reminder", "med tracker" and "refill". 4.5★, 244K reviews ([Play](https://play.google.com/store/apps/details?id=eu.smartpatient.mytherapy)).
- **Sehhaty**: "Sehhaty | صحتي", a bilingual title ([Play](https://play.google.com/store/apps/details?id=com.lean.sehhaty)).

Pattern: brand plus the job keyword in the title, and both languages for the Saudi market.

## Proposed listing (ASSUMPTION; keyword volumes unverified, check with Play Console search terms after launch or a free ASO tool's Saudi data)

| Field | Arabic (primary, ar-SA) | English (en-US) |
| --- | --- | --- |
| Title (≤30) | `مُعِدّ: تذكير الدواء وملفك` (26) | `Muied: Pill Reminder & Records` (30) |
| Short description (≤80) | `تذكير الدواء والمواعيد، وملفك الطبي من كل المستشفيات. بلا حساب ولا إعلانات.` (75) | `Pill & appointment reminders plus your medical records. No account, no ads.` (75) |
| Keywords to work into the description | تذكير الدواء، منبه الدواء، مواعيد الأدوية، ملف طبي، سجل طبي، تقارير طبية، تحاليل، مواعيد المستشفى، فصيلة الدم، طوارئ 997، مشاركة مع الطبيب | pill reminder, medication tracker, medical records, health records, appointment reminder, emergency card, share with doctor, Arabic |
| Words to avoid | «صحتي», «وزارة الصحة», «سهيم» (impersonation and trademark risk), «تشخيص» as a claim | "diagnose", "doctor" as a claim (Doctor.AI is not a doctor) |

**Screenshots (8, Arabic first, real UI with demo data only).**

1. Next dose on Home: «لا تفوّت جرعة»
2. Records vault: «كل تقاريرك من كل المستشفيات»
3. Camera attach: «صوّر التقرير واحفظه»
4. Share PDF: «أعطِ الطبيب ملخصك في ثوانٍ»
5. SOS: «997 بلمسة»
6. Lock: «محمي ببصمتك»
7. Privacy: «بلا حساب، بلا سحابة، بلا إعلانات»
8. Doctor.AI with the disclaimer visible

**Rating prompt.** Use Google's in-app review API. Trigger once, after the 7th confirmed dose or after the first PDF share. Never trigger after a missed dose, in SOS, or in Doctor.AI. At most one prompt every 90 days. Medisafe users complain about repeated prompts ("Stop sending me review requests", App Store US review 2026-07-26).

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| App name and label | 3 | "Sehhaty \| صحتي" bilingual | `AndroidManifest.xml:6`; no `res/values-ar` | 🟠 Arabic users see a Latin name they can't search or say | Add `android:label="@string/app_name"` with `values/strings.xml` "Muied" and `values-ar/strings.xml` «مُعِدّ»; set `CFBundleDisplayName` per locale with `InfoPlist.strings` | S | 4 |
| Title and keywords | 1 | "Pill & Med Reminder" | No listing | 🔴 Nothing to rank | Use the proposed titles; put keywords in the first 3 lines of the description | S | 5 |
| Screenshots and graphics | 1 | 8 localized screenshots, feature graphic | `docs/screenshots/` empty while README links to it (`README.md:7-13`) | 🟠 README shows broken images; there are no store assets | Capture 8 screenshots per language with demo data (no real names or IDs); a 1024×500 feature graphic | M | 4 |
| Metadata hygiene | 3 | — | `pubspec.yaml:2` "A new Flutter project."; version hard-coded in About (`about_page.dart:7`) | 🟡 The About version will drift from the build | Set the pubspec description; read the version from the package at runtime (ASSUMPTION: adding `package_info_plus` is acceptable) | S | 2 |
| Ratings strategy | 1 | 4.5★+ with 200K+ reviews | No prompt | 🟠 No ratings means low ranking | In-app review at a positive moment (rules above) | S | 4 |
| Store compliance (health) | 2 | Ada: CE statement, medical quality page | No privacy-policy URL in the app; Data safety form not filled | 🔴 Play requires a privacy policy and a Data safety form for health data (ASSUMPTION: Health apps declaration applies; check Play Console → App content) | Publish a privacy policy; Data safety: "no data collected" except Doctor.AI messages sent to the user-chosen provider, disclosed | S | 5 |
| Localized listing | 1 | Sehhaty AR+EN; MyTherapy 32 languages | None | 🟠 The Saudi market searches in Arabic | ar-SA primary, en-US secondary from day one | S | 4 |
| Category and tags | ? | Medisafe: Medical | — | 🟡 Pick "Medical" or "Health & Fitness" | "Medical" fits records and SOS; recheck the competition in that category after launch | S | 2 |
