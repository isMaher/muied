# Release runbook

How to ship Muied for $0: a signed APK on GitHub Releases, listed on IzzyOnDroid. No Google Play account ($25) is needed.

Optional free stores, later: Samsung Galaxy Store and Huawei AppGallery. Both take a signed APK or AAB and charge no fee. Each has its own review and content forms; reuse the privacy policy and terms URLs below.

- Privacy policy: https://ismaher.github.io/muied/privacy/
- Terms of use: https://ismaher.github.io/muied/terms/

## Before the first release

These must be done once. Release builds are not shippable until they are.

1. **Release signing.** `android/app/build.gradle.kts` still signs release builds with the debug key. Add a release `signingConfig` that reads `android/key.properties` (see "Signing"). An APK signed with the debug key cannot be updated later by a properly signed one.
2. **INTERNET permission.** Only the debug and profile manifests declare it. Add `<uses-permission android:name="android.permission.INTERNET"/>` to `android/app/src/main/AndroidManifest.xml`, or Doctor.AI will fail in release builds.
3. **Android backup off.** Set `android:allowBackup="false"` (and data extraction rules that exclude everything) in the main manifest, then update the privacy policy's "Phone backup" section.
4. **GitHub Pages on** for the policy and terms (Settings > Pages > Deploy from branch > `main` > `/docs`).

## Versioning

The version lives in `pubspec.yaml` as `version: X.Y.Z+N`.

- `N` (build number, Android `versionCode`) goes up by 1 on every release, including pre-releases. It never goes down and is never reused. Android refuses to install a lower one over a higher one.
- `Z` (patch): bug fixes only, no new screens, no schema change.
- `Y` (minor): new features, or any database schema change.
- `X` (major): a break in the export file format or anything that needs the user to act.
- Git tag: `vX.Y.Z` for a release, `vX.Y.Z-rc.K` for a pre-release. The tag must point at the commit that has that version in `pubspec.yaml`.

## Signing

The keystore and its passwords never go into git. `android/.gitignore` already ignores `key.properties`; keep the `.jks` file outside the repo.

Create the key once:

```sh
keytool -genkey -v -keystore ~/keys/muied-release.jks \
  -keyalg RSA -keysize 4096 -validity 10000 -alias muied
```

`android/key.properties` (local only):

```properties
storePassword=...
keyPassword=...
keyAlias=muied
storeFile=/Users/<you>/keys/muied-release.jks
```

Back up the `.jks` and both passwords in two places (for example a password manager and an offline USB drive). If the key is lost, no existing install can ever be updated; every user would have to uninstall, which deletes their data.

Record the signing certificate's SHA-256 once and publish it in the README, so users and IzzyOnDroid can check it:

```sh
keytool -list -v -keystore ~/keys/muied-release.jks -alias muied | grep SHA256
```

## Build

```sh
fvm flutter clean
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter test
fvm flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. Rename it `muied-X.Y.Z.apk`.

Check it:

```sh
apksigner verify --print-certs muied-X.Y.Z.apk   # must show the release cert, not "Android Debug"
shasum -a 256 muied-X.Y.Z.apk > muied-X.Y.Z.apk.sha256
```

Install it over the previous release on a real phone that has data in it. Open records, a reminder, an attachment and Doctor.AI before going further.

## Pre-release, then release

There are no Play percentages, so a GitHub pre-release stands in for a staged rollout.

1. Bump `pubspec.yaml`, commit, tag `vX.Y.Z-rc.1`, push the tag.
2. Create a GitHub **pre-release** for the tag. Attach the APK and the `.sha256` file. Write short notes: what changed, and "update over the old app; do not uninstall first, or your data is deleted".
3. Send the link to a few testers (friends, family, the old project team). Wait at least 3 days and at least 5 installs that updated from the previous version.
4. If nothing on the halt list happens, create the full release `vX.Y.Z` from the same commit with the same APK (rebuild only if the code changed, and then start again from step 1 with `rc.2`).
5. IzzyOnDroid picks up the new release from GitHub on its own once the app is listed (see below).

`gh` version of steps 2 and 4:

```sh
gh release create vX.Y.Z-rc.1 muied-X.Y.Z.apk muied-X.Y.Z.apk.sha256 \
  --prerelease --title "Muied X.Y.Z (test)" --notes-file notes.md
gh release create vX.Y.Z muied-X.Y.Z.apk muied-X.Y.Z.apk.sha256 \
  --title "Muied X.Y.Z" --notes-file notes.md
```

## IzzyOnDroid (first time only)

IzzyOnDroid is a free F-Droid-compatible repository that serves the APK from GitHub Releases. Requirements: free and open source license (MIT is fine), APK attached to a GitHub release, no proprietary tracking or ads libraries, APK size within their limit (about 30 MB).

1. Read the inclusion policy at https://apt.izzysoft.de/fdroid/ (the "Inclusion policy" page).
2. Add store metadata in the Fastlane layout so the listing has text and screenshots:
   - `fastlane/metadata/android/en-US/title.txt`, `short_description.txt` (80 characters max), `full_description.txt`, `images/phoneScreenshots/1.png` ...
   - The same under `ar/`.
   - `fastlane/metadata/android/en-US/changelogs/N.txt` for build number `N`.
3. Publish a full (not pre-) release with the APK attached.
4. Open a request in the IzzyOnDroid repo on GitLab (https://gitlab.com/IzzyOnDroid/repo/-/issues), using its "Inclusion request" template. Give the GitHub repo URL and the signing certificate SHA-256.
5. Answer the maintainer's questions in the issue. Later releases are picked up from GitHub without a new request.

Optional, later: the main F-Droid repository builds from source and needs a reproducible build; open a request at https://gitlab.com/fdroid/rfp only after IzzyOnDroid works.

## Halt criteria

Stop the rollout (do not promote the pre-release, or pull the release) if any of these happens:

- Any report of lost or wrong health data (records, medicines, doses, appointments, attachments).
- The app crashes on start, or after updating from the previous version, on any tester phone.
- A database migration error on any phone.
- Reminders stop firing on a phone where they worked on the previous version.
- The app lock lets someone in without authentication, or locks the owner out.
- Any data leaving the phone that the privacy policy does not describe.

There is no crash reporting, so the signals are tester messages and GitHub issues. Ask testers to report even small oddities during the pre-release.

## Rollback

Android cannot install a lower `versionCode` over a higher one, and the database cannot be downgraded. So "rollback" means shipping a fix forward:

1. Mark the bad GitHub release as a pre-release again (or delete it) so it is no longer "Latest".
2. Rebuild the last good code with a **new, higher build number** (`X.Y.Z+N+1`, patch bump), and publish it as the latest release.
3. That build must open a database already upgraded by the bad version. This is why migrations must be backwards-safe (below).
4. Post a GitHub issue with what happened and what users should do.

Never tell users to uninstall and reinstall to roll back. Uninstalling deletes all their data.

## Database migration rules

`lib/core/db/database.dart` holds `schemaVersion` and `onUpgrade`. Every schema change must follow these rules:

- **Copy the database file before `onUpgrade` runs.** Save it next to the original as `mouid.sqlite.bak-v<from>` (keep the last one only). If the migration throws, restore the copy and show an error instead of opening a half-migrated database.
- **Add, don't remove.** New columns are nullable or have a default. Do not drop or rename columns or tables in the same release that stops using them; drop them at least one release later.
- **The previous release's code must still work on the new schema.** Since the rollback build is the old code with a new build number, it must read and write a database with the extra columns. Test this: upgrade with the new build, then install the old code rebuilt with a higher build number, and use the app.
- **No data rewrites without a copy.** A step that deletes or merges rows (like the v2 dose-log clean-up) needs the backup above and a test with real-looking data.
- **One test per migration.** Add a drift migration test from every old `schemaVersion` to the new one.
- Bump the minor version (`Y`) for any schema change.

## Release checklist

- [ ] Version and build number bumped in `pubspec.yaml`
- [ ] Tests pass
- [ ] APK signed with the release key (`apksigner verify`)
- [ ] Installed over the previous release on a real phone with data
- [ ] Privacy policy still true for this version (new data stored? anything new leaving the phone?)
- [ ] Pre-release published with APK and SHA-256, testers told
- [ ] No halt criteria after 3 days
- [ ] Full release published; IzzyOnDroid shows the new version within a few days
