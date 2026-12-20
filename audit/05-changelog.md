# 05 · Changelog

## Baseline (2026-12-20, branch `audit` at 9ecc9f4, before any change)

| Check | Result |
| --- | --- |
| `dart analyze` | No issues |
| `flutter test` (local, Flutter 3.47.7) | 192 passed, 2 failed. One failure is `test/app/shell_test.dart` "about page shows original team credit", which timed out after 10 minutes (a hang, not an assertion). The whole run took 10m08s, almost all of it that hang. |
| CI | Did not run: the GitHub account is locked for billing |
| `flutter pub outdated` | All direct dependencies are current except `cupertino_icons` (unused) |

## Changes

Each fix branch adds its entries here when it merges into `audit`, with before/after.
