[English](README.md) | [简体中文](README.zh-CN.md)

# DailyTick

DailyTick is a task tracking and habit check-in app. Track daily progress, explore your history, and add notes to tasks or habits. Data is stored locally, with support for WebDAV backups and local database encryption. The app combines smooth animations with a clean, attractive design.

## Features

- **Daily check-ins:** manage habits, set daily or period targets, organize categories, and archive habits you want to keep for reference.
- **History and statistics:** view calendar heatmaps, progress summaries, and habit details. Arrange detail cards globally or separately for each habit.
- **Habit notes:** record notes and browse them by habit or in a searchable global summary, with controls for inclusion in the global list.
- **Animations and appearance:** smooth animations, light and dark themes, personalization options, and two selectable launcher icons.
- **Flexible home screen:** reorder habits and move them into a collapsible storage area with its own ordering.
- **Storage protection:** optionally require a password or enrolled system biometrics to open the storage area, with configurable reauthentication intervals.
- **Backup and migration:** local JSON import/export, WebDAV backups, and automatic cloud backups.
- **Optional database encryption:** protect the local database at rest, with a separate recovery password and recovery export tools.
- **Android widgets:** five home-screen widget layouts for viewing habits and checking in from the launcher (experimental).

> Storage authentication controls access to protected screens; it is separate from database encryption. Plain JSON exports contain readable habit data. See the [storage protection](docs/home-storage-auth.md) and [database encryption](docs/local-data-encryption.md) documentation for their scope and recovery behavior.

## Quick installation

Download the appropriate APK from the [latest release](https://github.com/ke4989/DailyTick/releases/latest). For most devices, use `app-arm64-v8a-release.apk`.

## Build from source

The repository currently contains the Android app. Run the commands below from a terminal with Flutter and Git available on `PATH`.

### Requirements

- A Flutter SDK that includes **Dart 3.14 or later, below 4.0**, matching the constraint in [pubspec.yaml](pubspec.yaml).
- Android Studio or the Android command-line tools, with the Android SDK and NDK required by the selected Flutter SDK.
- A compatible JDK. The project targets Java/Kotlin 17; the checked-in Gradle wrapper requires JDK 17 or later.
- Git and network access for the initial dependency downloads.
- An Android device with USB debugging enabled, or an Android emulator, to run the app.

Use Flutter's [Android setup guide](https://docs.flutter.dev/platform-integration/android/setup) to prepare your build machine. Check the toolchain and accept the Android SDK licenses if needed:

```sh
flutter doctor
flutter doctor --android-licenses
```

The repository includes its Gradle wrapper and pinned Android build-plugin versions. Use a toolchain compatible with those versions; the Android SDK levels and NDK version are supplied by Flutter in [the Android build configuration](android/app/build.gradle.kts).

### Get the source and dependencies

```sh
git clone https://github.com/ke4989/DailyTick.git
cd DailyTick
flutter pub get
```

If you downloaded a source ZIP, extract it and run `flutter pub get` from the directory containing `pubspec.yaml` instead. Keep the committed `pubspec.lock` when building this version.

### Run on a device or emulator

```sh
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with an identifier from `flutter devices`.

### Build APKs

For a debug APK:

```sh
flutter build apk --debug
```

For one release APK containing ARMv7, ARM64, and x86_64:

```sh
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

For smaller release APKs, one per architecture:

```sh
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64,android-x64
```

Build outputs are written to `build/app/outputs/flutter-apk/`:

| File | Build / architecture |
| --- | --- |
| `app-debug.apk` | Debug |
| `app-release.apk` | Universal release |
| `app-armeabi-v7a-release.apk` | ARMv7 release |
| `app-arm64-v8a-release.apk` | ARM64 release |
| `app-x86_64-release.apk` | x86_64 release |

The application ID is `top.ke4989.dailytick`. The app version and base build number come from `pubspec.yaml`; Flutter adds architecture-specific version-code offsets for split APKs.

### Signing and upgrades

The current release configuration uses the build machine's **Android debug signing key**. A fresh machine normally has a different debug key, so a locally built APK is not guaranteed to update an APK installed from another machine. Installing an update requires the same application ID, a compatible signing certificate, and an acceptable version code. Keep the same APK architecture when upgrading between split builds.

For distribution, configure a signing key you control and retain it for future updates. Keep private keys and passwords out of version control. Back up your data before changing installations; uninstalling or clearing app data is not an upgrade procedure.

## Further documentation

- [Home storage and authentication](docs/home-storage-auth.md)
- [Note summaries](docs/note-summary.md)
- [Detail card ordering](docs/detail-card-order.md)
- [Local database encryption and recovery](docs/local-data-encryption.md)
- [Android widgets](docs/android-appwidgets.md)
- [Android launcher icons](docs/android-launcher-icons.md)

The [`docs/`](docs/) directory contains the main feature guides, including usage, backup behavior, and privacy boundaries.
