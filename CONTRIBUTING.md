# Contributing

Thanks for helping with Muied (مُعِدّ). Open an issue before large changes.

## The promise

> Free. No ads. No account. Your health records stay on your phone.

This line is in the README, the store listings and the privacy policy. Every change must keep it true. A pull request is not merged if it:

- adds a paywall, subscription or in-app purchase;
- adds an ad SDK, analytics, crash reporting or any tracking library, including ones "off by default";
- adds sign-up, login or any account;
- sends records, attachments, the profile, reminders or any other stored data off the phone without the user choosing to, every time (sharing a PDF and sending a Doctor.AI message are user actions);
- adds a new network call that the [privacy policy](docs/privacy/index.md) does not describe.

If a change needs any of these, open an issue first. The promise and the policy change together, or not at all.

## Privacy policy and terms

The policy and terms live in `docs/privacy/` and `docs/terms/`, in English and Arabic, and are published with GitHub Pages. If your change affects what the app stores, what leaves the phone, or what the app is for, update both languages in the same pull request and change the effective date.

## Database changes

Follow the migration rules in [docs/release.md](docs/release.md#database-migration-rules): add, don't remove; keep the previous release working on the new schema; one migration test per version.

## Development

See "Getting started" in the [README](README.md). Run `fvm flutter analyze` and `fvm flutter test` before you open a pull request.
