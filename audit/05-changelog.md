# 05 · Changelog

## Baseline (2026-12-20, branch `audit` at 9ecc9f4, before any change)

| Check | Result |
| --- | --- |
| `dart analyze` | No issues |
| `flutter test` (local, Flutter 3.47.7) | 192 passed, 2 failed. One failure is `test/app/shell_test.dart` "about page shows original team credit", which timed out after 10 minutes (a hang, not an assertion). The whole run took 10m08s, almost all of it that hang. |
| CI | Did not run: the GitHub account is locked for billing |
| `flutter pub outdated` | All direct dependencies are current except `cupertino_icons` (unused) |

## Local CI run (2026-12-20, branch `qa/local-ci` from `audit` at cdd4655)

GitHub Actions is locked for billing, so `tool/check.sh` now runs the CI steps locally (see CONTRIBUTING.md).

| Check | Result |
| --- | --- |
| `flutter pub get` | OK |
| `build_runner` | No changes to generated files |
| `flutter gen-l10n` | OK |
| `dart analyze` | No issues |
| `tool/ci_guards.sh` | OK. Warning only: `lib/core` still imports `lib/features` (M-56) |
| `dart format` | 79 files need formatting (warning only, M-32) |
| `flutter test --timeout 60s --coverage` | 398 tests: 397 passed, 1 failed |
| Line coverage | 73.5% (7,180 of 9,764 lines) |

The one failure is `test/app/shell_test.dart` "about page shows original team credit": the About row is off-screen at 360x690, so `tap(find.text('About'))` finds nothing. The test then never finishes, which hung `flutter test` before. `check.sh` now kills the stuck test process after 3 quiet minutes, so the run ends in about 3.5 minutes instead of hanging (the tests themselves take about 25 seconds).

## Changes

Each fix branch adds its entries here when it merges into `audit`, with before/after.
