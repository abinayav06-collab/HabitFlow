# Habit Tracker

A simple Flutter app for building daily habits. Add your habits, tick them
off each day, keep your streak going and get a daily reminder. Built during
the SamCore Solution internship.

## Features
- Login and sign up with Firebase (email and password); each user sees only
  their own habits
- Add, edit (swipe right) and delete (swipe left) habits
- Daily check-off: tap a card or its circle to tick it
- Streaks per habit and overall (current and longest)
- Daily reminder notifications at the time you choose
- Calendar with green / yellow / grey days
- Progress tab with summary cards and a 7-day bar chart
- Settings: dark mode, reminders on/off, week start (Monday or Sunday),
  logout

## Tools used
- Flutter and Dart
- Provider (state management)
- sqflite (local database on the phone)
- Firebase Auth (login)
- flutter_local_notifications, timezone, flutter_timezone (reminders)
- table_calendar (calendar), fl_chart (chart)
- shared_preferences (settings)
- flutter_launcher_icons, flutter_native_splash (icon and splash)

## Folder structure
```
lib/
  main.dart          app start, providers, theme, AuthGate
  models/            Habit, HabitLog
  providers/         HabitProvider (habits, logs, streaks), SettingsProvider
  screens/           Splash, Login, Sign Up, Home, Add/Edit Habit,
                     Calendar, Progress, Settings
  services/          DatabaseHelper (sqflite), AuthService (Firebase),
                     NotificationService (reminders)
  utils/             theme, streak maths, time parsing, habit icons
  widgets/           habit card, streak badge, login widgets
test/                unit and widget tests
docs/                technical notes and test report
assets/icon/         app icon
```

## Database tables
| Table | Columns |
|---|---|
| `habits` | id, name, category, reminderTime, createdAt, userId |
| `habit_logs` | id, habitId (links to habits.id), date (yyyy-MM-dd), completed |

## How to run
1. Put your own `google-services.json` (from the Firebase console, Android
   app `com.example.intern`, Email/Password sign-in turned on) in
   `android/app/`.
2. Install the packages:
   ```
   flutter pub get
   ```
3. Connect an Android phone (USB debugging on) or start an emulator, then:
   ```
   flutter run
   ```

Note: sqflite and the reminders only work on Android (and iOS). The app does
not run properly on Chrome or Windows.

Run the tests with `flutter test`.

## Build the release APK
1. Create your own keystore and `android/key.properties` (see
   `android/key.properties.example`).
2. Build:
   ```
   flutter build apk --release
   ```
3. The APK is saved at `build/app/outputs/flutter-apk/app-release.apk`.

If the release build fails with `package net.jonhanson.flutter_native_splash
does not exist`, run `flutter clean` and build again (a debug build was
left over).

The keystore (`*.jks`), `android/key.properties` and `google-services.json`
are private and are never committed to this repository.
