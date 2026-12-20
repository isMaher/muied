# Muied (مُعِدّ)

**Free. No ads. No account. Your health records stay on your phone.**

A private health companion for your phone: keep your medical records, medicine and appointment reminders, and emergency numbers in one place.

## Screenshots

| Home | Records | Reminders |
| --- | --- | --- |
| ![Home](docs/screenshots/home.png) | ![Records](docs/screenshots/records.png) | ![Reminders](docs/screenshots/reminders.png) |

| Doctor.AI | SOS |
| --- | --- |
| ![Doctor.AI](docs/screenshots/doctor-ai.png) | ![SOS](docs/screenshots/sos.png) |

## Features

- Records with attachments and search.
- Medicine and appointment reminders with local notifications.
- SOS page with Saudi emergency numbers.
- PDF sharing, so you can hand a summary to your doctor.
- Doctor.AI, an optional chat assistant. It uses free models through OpenRouter by default, or any OpenAI-compatible server you set, such as Ollama. It is off until you add a key or your own server.
- App lock with the device's biometrics or passcode.
- Arabic and English, with full right-to-left layout.

## Privacy

There is no account, no cloud, no analytics, no ads and no crash reporting. Your records, attachments and reminders stay on the phone in a local database. The developer never receives them.

The one exception is Doctor.AI, which is off until you set it up. When you use it, it sends the questions you type (and the recent chat) to the AI service you choose: OpenRouter (US) with your own key by default, or your own server such as Ollama. Your profile and records are not sent. Chats are not saved.

- Privacy policy: [English](https://ismaher.github.io/muied/privacy/) · [العربية](https://ismaher.github.io/muied/privacy/ar/)
- Terms of use: [English](https://ismaher.github.io/muied/terms/) · [العربية](https://ismaher.github.io/muied/terms/ar/)

## Getting started

The project uses [FVM](https://fvm.app) to pin the Flutter version (see `.fvmrc`).

```sh
fvm install
fvm flutter pub get
fvm dart run build_runner build
fvm flutter run
```

### Tests and goldens

```sh
fvm flutter test --exclude-tags golden   # everything except the goldens
fvm flutter test --tags golden           # compare the screen goldens
fvm flutter test --tags golden --update-goldens   # regenerate them
```

The goldens in `test/screens/goldens/` cover Home, Records, Reminders, SOS, Doctor.AI and Share in English and Arabic, light and dark, with fake data and a fixed clock (15 June 2024, 12:00). The tests in `test/screens/` load the app's bundled fonts, so text renders as real glyphs. Font rendering differs a little between macOS and Linux, so regenerate the images on the platform that compares them. After a deliberate UI change, regenerate and review the image diff in the commit.

### Doctor.AI with Ollama

1. Install [Ollama](https://ollama.com) and pull the model:
   ```sh
   ollama pull medgemma
   ```
2. In the app, open Doctor.AI settings and set the endpoint:
   - Android emulator: `http://10.0.2.2:11434`
   - Physical phone: `http://<your-computer-LAN-IP>:11434` (start Ollama with `OLLAMA_HOST=0.0.0.0` so the phone can reach it)
3. The model name defaults to `medgemma`; change it if you pulled another one.

## Architecture

- Riverpod 3 for state
- go_router for navigation
- drift (SQLite) for local storage
- flutter_local_notifications for reminders
- pdf and printing for sharing
- local_auth for the app lock

```
lib/
  app/        app shell, router, theme, settings
  core/       database, models, notifications, lock
  features/   home, records, reminders, sos, share, doctor_ai, profile, onboarding, more
  l10n/       Arabic and English strings
  ui/         design tokens
```

## History

A remake of our 2023 CSC496/497 graduation project "Digital Patient Assistant" at King Saud University, supervised by Prof. Abdelmonim Artoli. Original team: Khalid AlDawood, Abdulelah Bahattab, Abdullah Alhejaily, Anas Alzahrani, Issam Maher Rashwan.

## Disclaimer

Muied is not a medical device and Doctor.AI is not a doctor; it can be wrong. For emergencies, call 997. See the [terms of use](https://ismaher.github.io/muied/terms/).

## Releases

Signed APKs are on [GitHub Releases](https://github.com/isMaher/muied/releases). How releases are made: [docs/release.md](docs/release.md). Contributing: [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).

## ملخص بالعربية

مُعِدّ تطبيق صحي خاص بك: سجلاتك الطبية، وتذكيرات الأدوية والمواعيد، وأرقام الطوارئ السعودية في مكان واحد. مجاني، بلا إعلانات، وبلا حساب، وسجلاتك الصحية تبقى على جوالك. مساعد Doctor.AI اختياري ومتوقف حتى تُعدّه، وعند استخدامه يرسل الأسئلة التي تكتبها فقط إلى خدمة الذكاء الاصطناعي التي تختارها. المساعد ليس طبيبًا؛ في الحالات الطارئة اتصل على 997.

[سياسة الخصوصية](https://ismaher.github.io/muied/privacy/ar/) · [شروط الاستخدام](https://ismaher.github.io/muied/terms/ar/)
