# Technical Notes

## Layers
| Layer | Folder | What it does |
|---|---|---|
| Screens | `lib/screens/` | What the user sees. Screens read data from the providers and call their methods; they never touch the database directly. |
| Providers | `lib/providers/` | `HabitProvider` keeps the logged-in user's habits, logs and streaks in memory and tells the screens to rebuild (Provider / ChangeNotifier). `SettingsProvider` keeps dark mode, reminders and week start, saved with shared_preferences. |
| Services | `lib/services/` | Talk to the outside world: `DatabaseHelper` (sqflite), `AuthService` (Firebase Auth), `NotificationService` (local notifications). |
| Models | `lib/models/` | Plain data classes `Habit` and `HabitLog` with `toMap` / `fromMap`. |
| Utils | `lib/utils/` | Pure helpers: theme colours, streak maths, reminder time parsing, habit icons. |

## Database
File `habits.db` on the phone (sqflite, version 2).

**habits**
| Column | Type | Notes |
|---|---|---|
| id | INTEGER | primary key, auto increment |
| name | TEXT | required |
| category | TEXT | default `General` |
| reminderTime | TEXT | e.g. `08:30`; NULL means no reminder |
| createdAt | TEXT | ISO date-time |
| userId | TEXT | Firebase uid of the owner |

**habit_logs**
| Column | Type | Notes |
|---|---|---|
| id | INTEGER | primary key, auto increment |
| habitId | INTEGER | foreign key to `habits.id`, ON DELETE CASCADE |
| date | TEXT | `yyyy-MM-dd` |
| completed | INTEGER | 1 = done |

**How they are linked:** one habit has many logs (one per day it was
ticked). `habit_logs.habitId` points to `habits.id`. Deleting a habit also
deletes its logs. An index on `(habitId, date)` keeps lookups fast, and the
app never saves two logs for the same habit on the same day. Logs have no
userId; they belong to a user through their habit.

## Streak calculation
`lib/utils/streak_calculator.dart` works on a list of `yyyy-MM-dd` dates.
Duplicates are removed with a Set, so order and repeats don't matter.

- **Current streak:** start from today. If today is not ticked yet, start
  from yesterday instead (the streak stays alive until the day is over).
  Then count back one calendar day at a time while each day is ticked.
- **Longest streak:** sort the dates and find the longest run of days that
  follow each other.
- The previous day is found with `DateTime(y, m, d - 1)`, not by
  subtracting 24 hours, so clock changes can't skip a day.

The overall streak on Home counts days on which at least one habit was done.

## Reminders
`NotificationService` uses flutter_local_notifications.
1. At app start it loads the time zones and the phone's own time zone, and
   creates the Android channel "Habit Reminders".
2. When a habit with a reminder is saved, `zonedSchedule` schedules a
   notification for the next time that clock time comes round, repeating
   every day (`DateTimeComponents.time`). The habit id is used as the
   notification id, so edit and delete can cancel the right one.
3. Exact alarms are used when Android allows them; otherwise an inexact
   alarm (may be a few minutes late).
4. After login, all of that user's reminders are scheduled again; on logout
   all reminders are cancelled. The Settings switch does the same.
5. Reminders survive a phone restart (boot receiver in the manifest).

## Firebase login flow
1. `main()` calls `Firebase.initializeApp()` before the first screen.
2. `AuthService` wraps Firebase Auth: sign up (and save the display name),
   sign in, sign out, password reset. Firebase error codes are turned into
   short, friendly messages.
3. `AuthGate` listens to the logged-in user id. No user: Login screen. A
   user: the main screen with the four tabs. Firebase remembers the login,
   so the app opens straight to Home next time.
4. The same user id is passed to `HabitProvider.setUser`, which clears the
   old data, loads only habits `WHERE userId = uid`, and reschedules that
   user's reminders.
