# Market and competitive scorecard (Market & Competitive Analyst)

Full teardowns are in `../01-competitive-benchmark.md`.

## Market facts

| Fact | Value | Source |
| --- | --- | --- |
| Saudi smartphone penetration | about 90%, 35M+ smartphone users (paid-report figure) | [Ken Research via MarketResearch.com](https://www.marketresearch.com/Ken-Research-v3771/Saudi-Arabia-Mobile-Health-Apps-42973273) |
| Saudi mHealth apps market | about $1.2B (Ken Research). Wider "digital health" estimates range from $1.5B to $4.4B for 2025, depending on scope. | [Ken Research](https://www.kenresearch.com/saudi-arabia-mobile-health-apps-market), [MarketsandMarkets](https://www.marketsandmarkets.com/Market-Reports/geography/digital-health-market/Saudi-Arabia), [P&S](https://www.psmarketresearch.com/market-analysis/saudi-arabia-digital-health-market-report) |
| Sehhaty reach | over 24M users; 10M+ Play installs; 2.0M App Store SA ratings | [Play](https://play.google.com/store/apps/details?id=com.lean.sehhaty); iTunes Search API |
| Reminder leaders in KSA (iOS) | Medisafe 4.68★ (4,340 SA ratings); MyTherapy 4.70★ (1,344) | iTunes Search API, `country=sa` |
| Medisafe pricing shift | Fully paid outside the US ($4.99/mo, $39.99/yr) after a 14-day trial | [Medisafe help](https://help-center.medisafe.com/en/articles/13052285-medisafe-is-now-a-fully-paid-app-for-users-outside-the-u-s) |
| Ada | No Arabic (7 languages) | [Play](https://play.google.com/store/apps/details?id=com.ada.app) |
| Apple Health Records | US, UK and Canada providers only | [Apple](https://support.apple.com/guide/healthregister/apd12d144779/web) |

**Positioning gap.** No free, ad-free, account-free, Arabic-first app combines a private record vault for several hospitals, reminders, and a doctor PDF. Medisafe now charges Saudi users. MyTherapy shows ads. Sehhaty holds only MoH data, and Ada and Apple Health Records don't serve Arabic or Saudi users. **ASSUMPTION**: no local Arabic app already fills this. *Check: search Play SA for "تذكير الدواء" and "ملف طبي" and list the top 10 with ratings.*

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Positioning statement | 4 | Medisafe: "#1 pill reminder"; Sehhaty: "National Population Health Platform" | README line 3 lists features but no audience or reason to choose it; `l10n/app_localizations_en.dart:32` has a good line | 🟠 No one-line "for whom, against what" | Adopt: "Your private medical file across every hospital, with reminders. Free, no account, no ads." / «ملفك الطبي الخاص من كل المستشفيات، مع تذكير الدواء. مجاني، بلا حساب، بلا إعلانات.» | S | 4 |
| Differentiation vs Sehhaty | 6 | Sehhaty is the default app on every Saudi phone | Muied records include any hospital (`core/db/tables.dart:42-58`); Sehhaty reviewers say reports and labs are missing (App Store SA review 2026-12-08) | 🟠 Risk of looking like "another Sehhaty" | Position as the **complement**: "for the private-hospital records Sehhaty doesn't have". Never use MoH or Sehhaty branding (impersonation risk). | S | 4 |
| Differentiation vs Medisafe and MyTherapy | 5 | Free core, no ads | Muied is $0, with no ads or tracking SDKs (`pubspec.yaml:30-58`) | 🟠 The core reminder loop is weaker (see product.md), so switchers would be disappointed | Close rows 2–8 of the parity matrix before marketing to Medisafe switchers | M | 5 |
| Local fit | 7 | Sehhaty: Arabic and English, Saudi services | Saudi SOS numbers (`sos/sos_page.dart`), Arabic search normalisation (`records/search_normalize.dart:1-20`), RTL | 🟡 No Hijri dates; notification language follows the device, not the app (`reminders/reminders_sync.dart:63-67`) | Hijri display option for record and appointment dates; use the app locale in notifications | M | 3 |
| Platform coverage | 5 | Medisafe and MyTherapy: Android + iOS + watch | Spec: Android first, iOS second; no Wear OS | 🟡 iOS notifications lack actions (`core/notifications/notification_service.dart:177`) | Ship Android to Play first; fix the iOS action category before any iOS release | S | 2 |
| Store presence | 1 | All five are live with millions of installs | Kickoff: "not in any store" | 🔴 No market feedback at all | Play internal test track → closed test with 20 testers → production in SA (ASSUMPTION: the closed-test requirement for new personal accounts still applies; check Play Console) | M | 5 |
| Expansion (Syria, charity) | 5 | MyTherapy: 32 languages | The spec mentions Syria reuse; SOS numbers are Saudi-only | 🟡 Hard-coded Saudi numbers | Make the emergency numbers per country (setting); keep Arabic as the base | S | 2 |
| Trust and credibility | 4 | Ada: CE-marked, medical quality page | `features/more/about_page.dart` has purpose, privacy and credit; no privacy-policy URL; Doctor.AI has a disclaimer (`doctor_ai/doctor_ai_strings.dart:13-16`) | 🟠 A health app needs a public privacy policy and a clear "not a medical device" statement before it goes on a store | Publish a privacy policy page (GitHub Pages, $0) and link it in About and the listing | S | 4 |
