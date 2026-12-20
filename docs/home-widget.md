# Home-screen widget

Android only for now. The widget shows the next dose today and a big SOS button.

| Part | File |
| --- | --- |
| Data builder (pure, tested) | `lib/features/widget/widget_data.dart` |
| Sync and tap routing | `lib/features/widget/widget_sync.dart` |
| Provider | `android/app/src/main/kotlin/io/github/ismaher/mouid/NextDoseWidgetProvider.kt` |
| Layout, strings | `android/app/src/main/res/layout/next_dose_widget.xml`, `values/strings.xml`, `values-ar/strings.xml` |

## How it stays current

- The app saves today's and tomorrow's remaining doses after every reminders resync (start, resume, language change, saved reminder) and when a dose is marked taken, skipped or undone.
- The provider shows the first saved dose still ahead of the clock on the current day, so the widget moves on by itself between launches. The app asks for a redraw at each dose time and at midnight (`HomeWidget.scheduleWidgetUpdates`; exact when the exact-alarm permission is on).
- After two days without opening the app, the widget says "Open the app to update".
- With the app lock on, no medicine name is saved: the widget reads "Next dose at 20:00".
- Texts follow the app language, not the phone language. Arabic flips the layout.
- Taps: the dose area opens Reminders (`muied://reminders`); SOS opens the SOS page (`muied://sos`). With the lock on, the lock screen comes first; its Emergency button works without unlocking.

## iOS (not done)

A WidgetKit widget needs a Widget Extension target, which is added in Xcode (File > New > Target > Widget Extension) and an App Group shared by the app and the extension, both set under Signing & Capabilities. Both steps need the Xcode GUI and an Apple developer team, so they are left out. To add it later:

1. Add the Widget Extension target and an App Group (for example `group.io.github.ismaher.mouid`) to the Runner and the extension.
2. Call `HomeWidget.setAppGroupId(...)` at start and drop the Android-only check in `WidgetSync.attach`.
3. In the extension, read the same keys (`doses`, `valid_until`, `header`, `empty`, `stale`, `sos`, `rtl`) from `UserDefaults(suiteName:)` and build a timeline with one entry per dose time.
4. Use `widgetURL` / `Link` with `muied://sos` and `muied://reminders`; register the `muied` URL scheme in `Info.plist`.
