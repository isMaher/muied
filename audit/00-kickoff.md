# 00 · Kickoff (CEO)

## Mission

Take Muied (مُعِدّ) from a working graduation-project remake to an app that holds up against the best personal-health apps. Audit it from every angle, benchmark it against the leaders, then ship the improvements that matter most. Each one is tested, measured and reversible.

## Inputs (confirmed from the repo; nothing was supplied, so the rest are defaults)

| Input | Value | Source |
| --- | --- | --- |
| App | Muied (مُعِدّ), package `mouid` | `pubspec.yaml`, `README.md` |
| What / who | A private, on-device health companion for patients who see several hospitals: medical records with attachments, medicine and appointment reminders, a PDF to share with a doctor, an SOS page with Saudi numbers, the Doctor.AI chat, and an app lock. Arabic and English. | `README.md`, `docs/specs/2026-12-20-mouid-design.md` |
| Category | Consumer health: personal health records plus medication reminders | spec |
| Stack | Flutter 3.47.7 (FVM), Dart 3.13, Riverpod 3, go_router, drift (SQLite), flutter_local_notifications, local_auth, pdf/printing, OpenRouter or Ollama for Doctor.AI | `pubspec.yaml` |
| Codebase | https://github.com/isMaher/muied, `~/IdeaProjects/mouid`, branch `audit` | git |
| Known pain points | Open items from the 2026-12-20 stop: permissions requested at launch, the SOS "Call 997" banner does not dial, notification taps do not navigate, notification language ignores the app locale, duplicated screen-local widgets, test suite and CI never confirmed green | handoff notes |
| Data available | None: no analytics, reviews, tickets or crash logs. The app is not in any store. | ASSUMPTION |
| Constraints | One developer (the owner). $0 budget: free tiers and the free `openrouter/free` model only. Local-first and no account (spec non-goal). Never commit `.ref/`, which holds student IDs. No AI attribution in commits. Nothing is pushed until the owner says so. | spec, owner's standing rules |
| Benchmarks | Not given. Picked: **Medisafe** (category leader in medication reminders), **Apple Health (Health Records + Medications)** (best-in-class records and design), **MyTherapy** (free, privacy-respecting reminders), **Sehhaty (صحتي)** (the Saudi national health app and the local user's baseline), **Ada Health** (leader in AI symptom chat). These cover each core job: reminders, records, local market and AI chat. | CEO |

## Baseline (measured 2026-12-20, before any change)

| Check | Result |
| --- | --- |
| `dart analyze` | No issues |
| `flutter test` | see `05-changelog.md` (baseline run) |
| CI on `main` | ❌ Did not run. GitHub: "account is locked due to a billing issue". This is not a code failure. |
| Codebase size | 52 Dart files in `lib/` (19.8k lines, 5.8k of them generated drift code); test code: 3.4k lines |

## Assumptions

1. A1. This is a portfolio and charity piece, not a revenue product. Monetization is judged as "sustainable at $0 with no dark patterns", not as revenue. *Check: ask the owner.*
2. A2. Target users are Arabic-first patients in Saudi Arabia, with later reuse in Syria (spec). Store target: Google Play first. *Check: the spec says "Android first".*
3. A3. Local-first and no account stay fixed. Cloud sync is out of scope.
4. A4. Without users there is no usage data, so pain points come from code evidence, competitor reviews and heuristics, each marked as such.
5. A5. Anything visible to production users means a store release. There is none, so UI changes ship on the branch, and pushing waits for the owner.

## Critical questions (continuing on the defaults; answers can change the roadmap at the Phase 4 gate)

1. Is this a portfolio and charity app ($0, no monetization), or should it earn money? *Default: no monetization.*
2. Should it stay strictly local-first and account-free? *Default: yes.*
3. Is the target Google Play in Saudi Arabia, or a demo only? *Default: store-ready for Play in Saudi Arabia.*
4. Can GitHub billing be fixed so CI runs? *Default: I verify locally until it is.*
5. Is Doctor.AI kept, as a hosted free model by default? *Default: yes, opt-in with a clear data notice.*

## Team mapping

21 roles are run by 5 parallel audit agents. Each writes one scorecard per role in `02-scorecards/`.

| Agent | Roles |
| --- | --- |
| Research & Growth | Market & Competitive Analyst, User Researcher, CPO, ASO, Monetization, Customer Success, Growth/Analytics |
| Design | UX, UI/Visual, Accessibility, Content & UX Writer, Localization |
| Engineering | CTO, Software Architect, Mobile Lead, Backend Lead (local data + AI client) |
| Quality & Ops | Performance, QA, DevOps/SRE |
| Trust | Security, Legal & Privacy |

The CEO (orchestrator) runs the cross-review, synthesis, backlog and roadmap.
