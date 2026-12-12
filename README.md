# Islam114

Islam114 is a Flutter app for reading the Quran and Hadith, checking local prayer times and Qibla, and keeping a private prayer and Tasbeeh journal.

## Run and verify

Use Flutter 3.50.3 and Dart 3.14. Android builds use JDK 21 and the Android SDK and NDK versions selected by Flutter. From the repository root, run:

```sh
flutter pub get
flutter test
flutter run
flutter build apk --debug
flutter build appbundle --release
```

The app bundles its Quran editions, Hadith collection, dictionaries, azan audio, and study book. Firebase Remote Config is optional at startup. Prayer times can use device location and a local calculation fallback.

## Settings and saved data

Settings apply immediately and are stored on the device. System theme follows the phone. The app offers English, Assamese, Bengali, Hindi, and Arabic interface locales. Some older labels fall back to English where an interface translation is missing. Quran, Hadith, dictionary entries, and the study book use their available editions. Darood has independent display and translation preferences.

Amal Namah preserves existing entries. Previously checked prayers become completed. Unchecked or absent records stay unlogged until the user enters a status. Qibla opens with the last location the user selected and refreshes a saved device location when foreground permission is available. It can display the bearing from true north on devices without a compass.

## Android azan alarms

On Android, open **Settings → Azan alarms**. Grant exact alarm access and notifications, then choose a daily clock time and a prayer label. These times follow the device clock and can be edited when local prayer times change. Android can launch the alarm when the app is in the background or the task has been dismissed. Playback uses the alarm volume, with a Stop action in the notification and the alarm settings. Android force-stop and a powered-off device prevent delivery. Full background playback is Android-only.

## Side-by-side Android preview

The downloadable preview uses its own Android package so it can sit alongside an older Islam114 installation. It starts with its own settings and saved data. To rebuild it, run `ORG_GRADLE_PROJECT_islam114Preview=true flutter build apk --debug`.

## Release signing

For a signed release, add the owner’s `android/key.properties` with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Keep the signing key and credentials outside source control. With no key configured, the release bundle is unsigned.

Before public distribution, verify the locked-screen alarm, dismissing the task, reboot recovery, notification Stop, and compass calibration on real Android devices. Have fluent readers review the interface and a qualified reviewer check the faith and science material for publication.
