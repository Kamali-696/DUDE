<div align="center">

<img src="assets/branding/logo.png" alt="Dude logo: a winking sea otter holding a planner page with a tick" width="160">

# ;DUDE

**A cheerful, offline planner for students.**

Classes, attendance, tasks and notes in one Android app, looked after by a small sea otter.

</div>

## Screenshots

**Light mode**

![Today, Schedule, Attendance and MoodSpace screens in light mode](docs/screenshots/light.png)

**Dark mode**

![Today, Tasks, Notes and More screens in dark mode](docs/screenshots/dark.png)

**Loading animation:** the tide rises and fills ";DUDE" while the otter floats in and winks.

![Four frames of the loading animation](docs/screenshots/loading.png)

## Features

| | |
| --- | --- |
| **Today** | Your classes, attendance and upcoming tasks on one screen, under a sky that changes with the time of day. |
| **Schedule** | A weekly timetable for theory and lab periods. Add extra, substitute, rescheduled or cancelled classes for a single date. |
| **Holidays** | Choose weekly days off and add festivals or breaks by date. Today, attendance, the widget and the morning briefing then show no classes. |
| **Attendance** | Mark classes present, absent or cancelled for any date, and tap again to undo. Compare your percentage with a minimum you choose. |
| **Tasks** | Priorities, due dates and time slots such as 11:30 AM – 12:30 PM, with a reminder at the start. |
| **Notes** | Searchable notes with an optional subject and up to three photos. |
| **Idea Vault** | Collect ideas with a category, a priority and a status from inbox to completed. |
| **MoodSpace** | Pick a mood and get a short quote. The otter's face and shell change to match. |
| **Notifications** | A morning briefing, task deadlines and your own daily reminders. |
| **Home screen widget** | Your current or next class, attendance and tasks due, kept up to date without opening the app. |
| **Appearance** | Pastel light mode, vivid dark mode, or automatic. |
| **Backup** | Export your data to a JSON file and restore it later. |

### Set up notifications

1. Open Dude and tap **Allow** when it asks to send notifications. Android blocks them until you do.
2. Go to **More → Settings → Notifications** and choose the ones you want.
3. If you see **Reminders may be late**, tap **Allow** so they can arrive at the exact minute.
4. Tap **Send a test notification** to check that it works.

If reminders still don't arrive, your phone may be stopping Dude in the background, as some realme, Xiaomi and vivo phones do. In the phone's settings, let Dude auto-launch and run in the background.

### Add the home screen widget

Go to **More → Settings → Home Screen Widget** and tap **Add**, or pick Dude from your phone's own widget list.

- Tap attendance or tasks on the widget to open that screen.
- The widget plans two weeks ahead, so open Dude at least that often to keep it up to date.
- Its colors follow the phone's light or dark mode, not the one chosen in Dude.

### Your data

Dude has no account and no server. Everything is stored in a database on your phone.

Uninstalling the app deletes that data, so export a backup first. Backups do not contain the photos attached to notes, only where they were stored.

## Getting started

You need:

- [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.14.4 or later
- The Android SDK
- An Android phone with USB debugging turned on, or an emulator

```sh
git clone https://github.com/Kamali-696/DUDE.git
cd DUDE
flutter pub get
flutter run
```

Android is the only platform the app is developed for. The other platform folders are Flutter's defaults.

### Install on a phone

```sh
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

`-r` updates the app and keeps its data. Avoid `flutter install`, which uninstalls the old version first and erases it.

Release builds are currently signed with the debug key of the computer that built them. That is fine for personal use, but an update must be built on the same computer, and publishing the app needs a proper signing key.

## Development

```sh
flutter analyze
flutter test
```

After changing a database table or DAO, regenerate the Drift code:

```sh
dart run build_runner build
```

The mascot and logo are drawn in code, in `lib/core/widgets/dude_mascot.dart`. After changing the mascot or logo, regenerate the launcher icons and widget images:

```sh
flutter test tool/generate_app_icon.dart
```

The themed icon and notification icon are separate vector files in `android/app/src/main/res/drawable/`.

### Project layout

```text
lib/
  main.dart     Entry point
  app/          App setup and navigation
  core/         Database, theme, utilities and shared widgets
  features/     One folder per feature: screen, data and providers
test/           Automated tests, arranged like lib/
tool/           Icon and widget image generator
assets/         Logo and fonts
android/        Android project, icons and launch screen
```

### Built with

- [Flutter](https://flutter.dev)
- [Riverpod](https://riverpod.dev) for state
- [go_router](https://pub.dev/packages/go_router) for navigation
- [Drift](https://drift.simonbinder.eu) (SQLite) for storage
- [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) for reminders
