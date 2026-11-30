# German Learning App

A minimal, fully local Flutter app for personal German (`DE → EN`) vocabulary practice — no accounts, no cloud sync.

## Features

- **Vocabulary (DE → EN):** Add, search, edit, and delete German words or phrases with English translations. Preloaded on first launch with a curated 250-entry CEFR B1 starter pack (words and useful phrases) without overwriting any entries you already added.
- **Daily Quiz:** Picks up to 5 random entries from your local SQLite database and shows 4 English translation choices per question (1 correct + 3 wrong distractors drawn from other entries). Requires at least 4 entries with distinct English translations and explains this gracefully if your list is smaller.
- **Writing Practice:** Shows up to 5 random German words/phrases (with an optional toggle to reveal English translations) and a free-text writing area with no grading or validation. Draft text is auto-saved locally.
- **Local Storage:** SQLite via `sqflite` on Android and `sqflite_common_ffi` on Linux desktop.

## Running the App

### Prerequisites

- Flutter SDK (tested with Flutter 3.29.3 / Dart 3.7.2)

### Android (recommended mobile target)

1. Ensure Android licenses are accepted and a device or emulator is connected:
   ```bash
   flutter doctor --android-licenses
   flutter devices
   ```
2. Run on Android:
   ```bash
   flutter run -d android
   ```
   Or build a debug APK to sideload onto your phone:
   ```bash
   flutter build apk --debug
   ```
   The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

   *Note:* If your environment points `ANDROID_HOME` at an incomplete SDK (e.g. `/opt/android-sdk` without NDK `source.properties`), point it at your user Android SDK when building/running:
   ```bash
   ANDROID_HOME="$HOME/Android/Sdk" ANDROID_SDK_ROOT="$HOME/Android/Sdk" flutter build apk --debug
   ```

### Linux Desktop

```bash
flutter run -d linux
```

## Tests & Static Analysis

```bash
flutter analyze
flutter test
```
