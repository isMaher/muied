# Distribution

How Muied reaches phones for $0. There is no Google Play listing ($25 fee). Building and signing an APK is in [release.md](release.md); this page covers where the APK goes and how people install it.

| Channel | Cost | Status | Who reviews |
| --- | --- | --- | --- |
| GitHub Releases | Free | Main channel, works today | Nobody |
| Obtainium (auto-updates from GitHub) | Free | Works as soon as a release exists | Nobody |
| F-Droid (main repo) | Free | Possible, builds from source | F-Droid volunteers |
| IzzyOnDroid | Free | 🚨 Likely rejected, see below | IzzyOnDroid maintainers |
| Samsung Galaxy Store | Free | Optional, needs seller approval | Samsung |
| Huawei AppGallery | Free | Optional, needs ID check | Huawei |

Store text and screenshots live in `fastlane/metadata/android/{en-US,ar}/`. F-Droid, IzzyOnDroid and most F-Droid clients read that folder from the repo; Samsung and Huawei need the same text pasted into their consoles.

Rules for that text:

- Limits: title 30 characters, short description 80, full description 4,000, changelog 500. Arabic diacritics count, so «مُعِدّ» is 6.
- The full description and the README open with the promise: "Free forever, no ads, no account, and open source. Your health records stay on your phone." («مجاني دائمًا، بلا إعلانات ولا حساب، ومفتوح المصدر. سجلاتك الصحية تبقى على جوالك.»)
- Every feature named must exist in `lib/` on the release tag. The listing says records and attachments are encrypted on the phone and that backups are passphrase-locked files with no cloud copy; keep both languages true to the code.
- Arabic is written first, not translated from English. Keep the search words users type: تذكير الدواء، مواعيد الطبيب، سجل طبي، طوارئ.

## 1. GitHub Releases (main channel)

Tagging `vX.Y.Z` on `main` runs `.github/workflows/release.yml`. It attaches signed APKs and a `SHA256SUMS.txt` file to the GitHub release:

- `muied-vX.Y.Z-arm64-v8a.apk`: almost every phone from 2017 on. Link this one first.
- `muied-vX.Y.Z-armeabi-v7a.apk`: old 32-bit phones.
- `muied-vX.Y.Z-x86_64.apk`: emulators and a few tablets.
- `muied-vX.Y.Z-universal.apk`: works everywhere, bigger download.

Before tagging, add `fastlane/metadata/android/{en-US,ar}/changelogs/N.txt`, where `N` is the build number after the `+` in `pubspec.yaml`. Keep it under 500 characters.

## 2. How users install

### Obtainium (recommended, gets updates)

[Obtainium](https://github.com/ImranR98/Obtainium) installs and updates apps straight from GitHub Releases.

1. Install Obtainium from its GitHub releases page or from F-Droid.
2. Tap **Add App** and paste `https://github.com/isMaher/muied`.
3. Under **Filter APKs by regular expression**, enter `arm64-v8a` (or leave it empty and pick the file when asked).
4. Tap **Add**, then **Install**. Obtainium checks for new releases on its own.

### Direct APK with a SHA-256 check

1. Open the latest release at https://github.com/isMaher/muied/releases/latest.
2. Download `muied-vX.Y.Z-arm64-v8a.apk` and `SHA256SUMS.txt`.
3. Check the file before installing:
   - Computer: `sha256sum -c SHA256SUMS.txt --ignore-missing` (Linux), or `shasum -a 256 muied-vX.Y.Z-arm64-v8a.apk` (macOS) and compare with the line in `SHA256SUMS.txt`.
   - Phone: a free checksum app (for example "Hash Checker" from F-Droid) shows the SHA-256 of the downloaded file; compare it with `SHA256SUMS.txt`.
4. Open the APK and allow "Install unknown apps" for the browser or file manager when Android asks.
5. To update, install the new APK over the old one. **Never uninstall first: uninstalling deletes all records and reminders.**

The README should also list the signing certificate's SHA-256 (see "Signing" in release.md). Users and stores can compare it with `apksigner verify --print-certs`.

### Droid-ify or another F-Droid client

[Droid-ify](https://github.com/Droid-ify/client) and Neo Store only show apps that are in an F-Droid-format repo (F-Droid or IzzyOnDroid). They work for Muied only after one of the listings below exists.

## 3. F-Droid main repository (free, builds from source)

F-Droid builds the app itself from the source code and signs it with its own key, unless the build is reproducible (then it can ship the developer's signature). Flutter apps are accepted.

1. Read https://f-droid.org/docs/Inclusion_Policy/ and https://f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/.
2. Make sure every dependency is free software (pub packages are; nothing from Google Play Services or Firebase is used).
3. Doctor.AI talks to OpenRouter, a non-free network service. Expect the **NonFreeNet** anti-feature label on the listing. That is a label, not a rejection.
4. Open a request at https://gitlab.com/fdroid/rfp/-/issues, or send a merge request to https://gitlab.com/fdroid/fdroiddata with a build recipe. Volunteers review it; this can take weeks.
5. If F-Droid signs with its own key, users cannot switch between the F-Droid build and the GitHub build without uninstalling (which deletes data). Say this on the README once the F-Droid listing exists.

F-Droid has no rule against AI-assisted code in its inclusion policy as of December 2026 (an interim policy was proposed in gitlab.com/fdroid/admin issue 699). Check again before submitting.

## 4. IzzyOnDroid (🚨 likely rejected today)

IzzyOnDroid is a free F-Droid-format repo that serves the developer's own APK from GitHub Releases. Its inclusion policy (https://izzyondroid.org/docs/general/AppInclusionPolicy/, checked 2026-12-20) requires:

- An OSI/FSF free license (MIT is fine) and public source code.
- APKs attached to GitHub release tags, signed with a release key, not debuggable, about 30 MB or less each. The per-ABI APKs fit; the universal APK must be checked.
- Fastlane metadata in the repo: short and full description, icon, screenshots. Done in `fastlane/metadata/android/`.
- No trackers or ads at all for apps that handle sensitive data. Muied has none.
- Release tags that match the version name or version code (`v1.0.0` for `1.0.0`).

Two rules in the same policy will most likely block Muied:

- **"Apps acting as front-ends for LLMs, or integrating with such services, are rejected."** Doctor.AI integrates with OpenRouter and Ollama.
- **"We are strongly opposed to apps which are fully or in part created by generative AI tools."** Code written with AI help counts. The policy says hiding this and being found out later moves the app to rejected.

Options:

1. Skip IzzyOnDroid. Use GitHub Releases, Obtainium and F-Droid. (Recommended.)
2. Ask first: open an issue at https://codeberg.org/IzzyOnDroid/repodata/issues, say how the code was written and that Doctor.AI is optional, and ask whether it can be listed. Do not submit without saying this.

If they say yes, the request goes to the same Codeberg tracker with the `[AppRequest]` template. It asks you to confirm you are the developer, that the app follows the policy, that it is not already listed, and that the Fastlane folder exists. Give the repo URL and the signing certificate SHA-256. Later releases are picked up from GitHub on their own.

## 5. Samsung Galaxy Store (optional)

- Cost: no sign-up or yearly fee (Samsung's Galaxy Store FAQ). Samsung takes a share only of paid sales, which Muied does not have.
- Catch: to publish any app, even a free one, the Seller Portal account needs **commercial seller status**. Samsung's forum answers say this can mean registering as a business, even for one person. The country cannot be changed after sign-up.

Steps:

1. Sign up at https://seller.samsungapps.com with a Samsung account and request commercial seller status.
2. Once approved, add a new Android app, upload the release APK (universal, or the arm64 one), and paste the title and descriptions from `fastlane/metadata/android/`.
3. Fill in the content rating and privacy forms. Privacy policy URL: https://ismaher.github.io/muied/privacy/
4. Upload the same screenshots and submit for review.
5. Galaxy Store updates the app itself; upload each new APK there too. Use the same signing key as GitHub so users can move between them without reinstalling.

## 6. Huawei AppGallery (optional)

- Cost: free to register (third-party guides; Huawei's own pages do not list a fee).
- Identity check: an individual account needs an ID document and a bank card for verification. Nothing is charged; review takes about 1–2 working days. The country and the individual account type cannot be changed later.

Steps:

1. Register at https://developer.huawei.com/consumer/en/ and complete individual identity verification.
2. In AppGallery Connect, create an app with package `io.github.ismaher.mouid`, upload the release APK, and paste the store text from `fastlane/metadata/android/`.
3. Fill in the content rating, privacy policy URL and data questions. The app collects no data; Doctor.AI sends typed questions to a service the user chooses.
4. Submit for review. Upload each new release there too, signed with the same key.

## Owner actions

- 🚨 Decide on IzzyOnDroid: skip it (recommended) or ask the maintainers first, being open about AI-assisted code and Doctor.AI.
- 🚨 Capture the 8 screenshots per language listed in `fastlane/metadata/android/*/images/README.md`.
- 🚨 Publish the signing certificate SHA-256 in the README after the first signed release.
- Optional: Samsung seller status and Huawei identity check, if wider reach is worth the extra uploads.

Sources: [IzzyOnDroid inclusion policy](https://izzyondroid.org/docs/general/AppInclusionPolicy/), [IzzyOnDroid new app inclusions](https://izzyondroid.org/contributing/NewAppInclusions/), [F-Droid inclusion policy](https://f-droid.org/docs/Inclusion_Policy/), [F-Droid interim AI policy proposal](https://gitlab.com/fdroid/admin/-/issues/699), [Samsung Galaxy Store FAQ](https://developer.samsung.com/galaxy-games/faq.html), [Samsung forum: private seller](https://forum.developer.samsung.com/t/upload-an-android-app-game-as-a-private-seller/41239), [Huawei sign-up guide (Mobiroller)](https://support.mobiroller.com/en/?p=8247), [Huawei account guide (DEV)](https://dev.to/xhunmon/complete-guide-to-developer-qualification-and-account-registration-170g).
