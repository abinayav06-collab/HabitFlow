# HabitFlow

A simple Flutter habit tracker with an ocean teal and sunset orange theme.

## Features
- Add, edit (tap or swipe right) and delete (swipe left) habits
- Daily check-off with per-habit and overall streaks
- Daily reminder notifications (Android)
- Calendar of completed days and a weekly progress chart
- Firebase email and password login; each user sees only their own habits

## Built with
Flutter, Provider, sqflite, Firebase Auth, flutter_local_notifications,
table_calendar and fl_chart.

## Running it
1. Download `google-services.json` from your Firebase project (Android app
   `com.example.intern`, Email/Password sign-in enabled) and put it in
   `android/app/`. It is not in this repository on purpose.
2. `flutter pub get`
3. Connect an Android phone and run `flutter run`.

sqflite and reminders need Android; they do not run on Chrome or Windows.

## Tests
`flutter test`
