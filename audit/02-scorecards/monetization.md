# Monetization scorecard

Judged under kickoff assumption A1: a portfolio and charity piece, so the standard is "sustainable at $0 with no dark patterns", not revenue. *Check: the owner answers critical question 1.*

## What the category shows

| App | Model | User reaction | Source |
| --- | --- | --- | --- |
| Medisafe | $4.99/mo or $39.99/yr; fully paid outside the US after a 14-day trial | Paywall is the top theme: 26 of 102 recent 1–3★ US reviews. Examples: "locking people out of their medical data", "I lost all my progress". | [Price](https://help-center.medisafe.com/en/articles/8102603-how-much-does-medisafe-premium-cost), [paid outside US](https://help-center.medisafe.com/en/articles/13052285-medisafe-is-now-a-fully-paid-app-for-users-outside-the-u-s); App Store RSS |
| MyTherapy | Free with ads plus a paid no-ads tier | 10 of 41 recent low reviews mention ads; "Ads in a medication tracker?"; one paid user still sees ads ("$25 a year", 2026-01-27) | [Play](https://play.google.com/store/apps/details?id=eu.smartpatient.mytherapy); App Store RSS |
| Ada | Free to consumers | Few complaints about price | [Play](https://play.google.com/store/apps/details?id=com.ada.app) |
| Sehhaty, Apple Health | Free (government, platform) | — | Play; Apple |

**Lesson.** In this category, charging for or interrupting the reminder loop costs ratings fast. "Free, no ads, your data stays yours" is a selling point competitors have given up.

## Muied running costs

| Item | Cost | Evidence or check |
| --- | --- | --- |
| Hosting, backend | $0 (none) | Spec: no backend |
| Doctor.AI inference | $0 to the owner: the user brings an OpenRouter key; default model `openrouter/free` | `features/doctor_ai/ai_config.dart:5-6` |
| Google Play developer account | ASSUMPTION: $25 one-time. *Check: Play Console sign-up page.* | — |
| Apple developer program (iOS later) | ASSUMPTION: $99/yr. *Check: developer.apple.com/programs.* | — |
| Privacy policy hosting | $0 (GitHub Pages) | — |

## Scorecard

| Area | Score (1–10) | Leader benchmark | Evidence | Top issues | Fix | Effort (S/M/L) | Impact (1–5) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pricing promise | 8 | Apple and Sehhaty: free | No paywall, IAP or ads SDK (`pubspec.yaml:30-58`) | 🟡 Not stated anywhere users will see it | Say "Free. No ads. No account." in the listing, onboarding step 2 and About | S | 4 |
| Data ownership | 4 | Medisafe still allows export when locked out | No export or backup in `lib/` | 🔴 Users can't take their data out except as a PDF of selected records | Full export (encrypted backup) plus a readable export (PDF or CSV of everything) | M | 5 |
| Cost exposure (AI) | 7 | Ada absorbs the cost | User-supplied key (`doctor_ai/doctor_ai_strings.dart:46-54`) | 🟡 `openrouter/free` limits can change; the rate-limit message exists (`doctor_ai_strings.dart:73`) | Keep BYO-key; ship no shared key in the app (cost and abuse risk) | S | 2 |
| Sustainability | 5 | — | One developer, $0 (kickoff) | 🟡 No funding path for store fees or a future iOS release | Optional: a "Support this project" link (GitHub Sponsors) in About, never in the reminder or SOS flows; charity grants for the Syria use | S | 2 |
| Dark-pattern risk | 9 | — | No upsell screens | 🟢 None | Write the rule into `CONTRIBUTING` or the spec: no ads, no paywalled reminders, no data sale, ever | S | 3 |
