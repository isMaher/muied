# Muied (مُعِدّ)

A private health companion for your phone: keep your medical records, medicine and appointment reminders, and emergency numbers in one place, with nothing leaving the device.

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

There is no account and no cloud. Your records stay on the device in a local database. Doctor.AI, if you turn it on, sends the questions you type (and the recent chat) to the AI service you choose, which is OpenRouter by default. Your records are not sent. The API key is sent only to OpenRouter over HTTPS.

## Getting started

The project uses [FVM](https://fvm.app) to pin the Flutter version (see `.fvmrc`).

```sh
fvm install
fvm flutter pub get
fvm dart run build_runner build
fvm flutter run
```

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

Doctor.AI is not a doctor and can be wrong. For emergencies, call 997.

## License

MIT. See [LICENSE](LICENSE).

## ملخص بالعربية

مُعِدّ تطبيق صحي خاص بك: سجلاتك الطبية، وتذكيرات الأدوية والمواعيد، وأرقام الطوارئ السعودية في مكان واحد. لا حساب ولا سحابة، وتبقى بياناتك على جهازك. يدعم مساعد Doctor.AI نموذجًا مفتوحًا عبر Ollama، ولا يُرسل شيئًا خارج الجهاز إلا إذا حددت عنوانًا بنفسك. المساعد ليس طبيبًا؛ في الحالات الطارئة اتصل على 997.
