# Store images (English)

F-Droid clients (IzzyOnDroid, Droid-ify, Neo Store) read this folder. The Arabic folder `../../ar/images/` has the same layout; a client falls back to these English files when an Arabic one is missing.

- `icon.png`: 512 × 512, made from `assets/icon/icon.png` with `sips -z 512 512`.
- `featureGraphic.png` (optional): 1024 × 500.
- `phoneScreenshots/1.png` … `8.png`: shown in file-name order.

## Rules for screenshots

- Demo data only. No real names, ID numbers, phone numbers, hospitals' patient numbers or photos of real people or real reports.
- Demo profile: "Sara Ahmed", blood type O+, allergy "Penicillin", condition "Asthma", contact "Ahmed (brother)" with a 05x number that is clearly fake, such as `0500000000`.
- Phone in English, light theme, 1080 × 2400 or similar portrait size, status bar clean (full battery, no other notifications).
- PNG, no frames or added text for now. Captions can come later.

## The 8 screenshots

| File | Screen | What to show |
| --- | --- | --- |
| `1.png` | Home | Next dose card and an appointment countdown |
| `2.png` | Records | A list with a visit, a lab result, a prescription and a scan from two hospitals |
| `3.png` | Record detail | A lab result with a photo attachment (a blank or sample form, not a real report) |
| `4.png` | Share | The PDF picker with records selected, or the PDF preview |
| `5.png` | SOS | Emergency numbers (997 at the top) and the emergency card |
| `6.png` | Reminders | Medicines with their times, and the "Taken" state on one dose |
| `7.png` | Settings | App lock on, and the privacy text ("no account, no cloud") |
| `8.png` | Doctor.AI | One general question and the answer, with the "not a doctor" notice visible |

## How to capture

```sh
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0900
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false
adb exec-out screencap -p > 1.png
adb shell am broadcast -a com.android.systemui.demo -e command exit
```
