# Islam114 — 2.3.0.26 WINTER

Quran, Hadith, prayer times, Qibla, Tasbeeh and a private journal. `26` identifies the 2026 release. Android display version is **2.3.0.26 WINTER** and internal versionCode is **10**. Flutter's three-part project version is `2.3.0+10`; Gradle appends `.26 WINTER` for Android.

## What updates automatically?

| Change | Installed app behavior |
| --- | --- |
| Edit source or Quran JSON on GitHub | No change on phones. The content is bundled in the APK. |
| Publish a new APK/AAB | Users must install the update, manually or through their app store. Same application ID and signing key normally preserve local saved data. Uninstalling first is not required. |
| Publish Firebase controls through the configured admin backend | Connected compatible app builds receive the configuration stream. Closed/offline apps receive changes when they reconnect. |
| Maintenance end time | This WINTER build stops blocking at the deadline locally. Older builds need the server's scheduled reopening update. |

This change does not introduce remote Quran text downloads or executable hot updates. A future content-delivery system would need separately verified releases, authenticated manifests, atomic downloads, fallback copies and religious/editorial review. Pushing a repository commit alone is never such a system.

## Included improvements

The earlier monochrome badge contrast, native light/dark launch surface, screen-sized home banner decoding, safer local settings restore, Provider translation fix and nested feature gates are retained. All bundled content assets are unchanged.

- Four-part display-version comparison, including WINTER suffixes and older three-part versions.
- Red/yellow maintenance notice with HH:MM:SS:milliseconds estimate. It updates ten times a second only while visible, pauses in the background and recalculates after resume.
- Timed maintenance automatically ends on this device. Indefinite legacy maintenance is ignored by this build to prevent an unbounded offline lockout.
- The underlying navigator remains mounted under maintenance/update blocking screens, with hidden content and focus/tickers disabled.
- One live Firestore configuration stream. Unused forced-language/theme, device-block, announcement and push-message hooks are removed.
- Settings/Explore remain accessible outside app-wide maintenance; they cannot be remotely disabled through old feature flags.
- Admin v2.0 is included in `operations`, with password sign-in, server authorization, owner/master-key protection, required review, immutable history and timed server reopening.

## Build identity and migration

Production application ID is `com.azahar.islam114`. The former side-by-side Ops APK used `com.azahar.islam114.ops220x`; these are separate installations and saved-data stores. To update the original app, sign with its original key. Do not commit signing material.

The release version 2.3.0.26 is numerically newer than 2.2.0. Review your live minimum-version controls before distribution. Build codes must continue increasing even when display naming changes. Older app builds may not support four-part minimum versions; verify upgrade behavior against the actual old APK before enforcing required updates.

## Verify the source

Use a current stable Flutter SDK that resolves the checked-in dependencies, Java 17 and Android SDK with NDK 28.2.13676358. The inherited lockfile includes dependencies requiring Dart >=3.13.0-0. Review any dependency re-resolution by an older SDK.

```sh
flutter pub get
dart tool/version_check.dart
npm ci --prefix operations --ignore-scripts
npm test --prefix operations
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

GitHub Actions runs these checks and builds an unsigned AAB for verification. The standalone admin repository workflow additionally runs a Firestore emulator rule contract. These do not deploy production changes. An unsigned AAB cannot be directly installed.

Configure your original signing key through local `android/key.properties`, then build the Android ARM64 release.

```sh
flutter build apk --release --target-platform android-arm64
```

Output is `build/app/outputs/flutter-apk/app-release.apk`. ARM64 does not cover 32-bit-only devices. For Play distribution, prefer a signed AAB so Play serves the right architecture. Flutter split-ABI APKs can derive different version codes; inspect those codes and plan the upgrade path before mixing sideloaded split APKs with later universal APKs or store builds.

## Deploying the new administrator

Read `operations/README.md` and `operations/DEPLOYMENT_CHECKLIST.md` first. Hosting-only deployment will not activate secure v2.0 publishing. Functions, Secret Manager, approved password users, roles and the new rules are required. Cloud Functions needs a Blaze billing project; no plan or live service was changed here.

The ZIP contains source only. No new APK, live deployment, password or master key is included. See `WINTER_REVIEW.md` for executed checks and remaining device/cloud testing. Outstanding third-party content-rights verification remains documented in `CONTENT_SOURCES.md`.
