# Test Report

Fill in the **Result** column yourself (Pass / Fail plus a note).

## Automated tests (`flutter test`)

| # | File | Test | Expected result | Result |
|---|---|---|---|---|
| 1 | streak_calculator_test | currentStreak: no records gives 0 | 0 | |
| 2 | streak_calculator_test | only today ticked gives 1 | 1 | |
| 3 | streak_calculator_test | three days in a row ending today | 3 | |
| 4 | streak_calculator_test | a missed day in the middle stops the streak | 2 | |
| 5 | streak_calculator_test | today not ticked, yesterday ticked keeps the streak | 2 | |
| 6 | streak_calculator_test | last tick more than one day ago resets | 0 | |
| 7 | streak_calculator_test | duplicate dates count once | 2 | |
| 8 | streak_calculator_test | unsorted dates | 3 | |
| 9 | streak_calculator_test | date change at midnight | 3, 3, then 0 | |
| 10 | streak_calculator_test | longestStreak: no records | 0 | |
| 11 | streak_calculator_test | longestStreak: one day | 1 | |
| 12 | streak_calculator_test | longestStreak: duplicates and unsorted | 3 | |
| 13 | streak_calculator_test | longest differs from current | longest 4, current 2 | |
| 14 | widget_basics_test | habit card shows name and reminder time | both shown | |
| 15 | widget_basics_test | Home empty state | "No habits yet. Tap + to add your first habit." | |
| 16 | streak_test | streaks in HabitProvider (6 tests) | correct streaks from provider data | |
| 17 | streak_test | ticking twice never leaves two logs | one log at most | |
| 18 | streak_test | updateHabit and deleteHabit change the list | list updated | |
| 19 | streak_test | streak_calculator (5 tests, incl. month/year boundary) | correct counts | |
| 20 | completion_percent_test | daily completion percentage (9 tests) | 100%, 66.7%, 33.3%, 0%, no divide by zero | |
| 21 | add_habit_screen_test | empty form, spaces-only name, missing time, category fills name | red errors shown / name filled | |
| 22 | habit_flow_test | Home empty, Add Habit opens, saves and returns | new habit on Home | |
| 23 | edit_delete_test | swipe left Cancel / Delete | kept / removed | |
| 24 | edit_delete_test | tapping a card ticks it | ticked, Edit not opened | |
| 25 | edit_delete_test | swipe right edits; Update saves | change saved | |
| 26 | calendar_test | legend, habits, follows Home ticks | colours and list update | |
| 27 | progress_test | empty message, cards and chart follow a tick, bar colours, counts, time parsing | correct values | |
| 28 | login_screen_test | invalid email, short password, empty fields, valid login, auth error, validators | errors shown / sign in once | |
| 29 | auth_flow_test | user-wise data (2 tests) | each user sees only own data | |
| 30 | auth_flow_test | AuthGate: login opens Home, still logged in, logout asks first, forgot password | correct screen shown | |
| 31 | auth_flow_test | Sign Up: errors, mismatch, Firebase error, valid sign up; friendly messages | correct messages | |
| 32 | settings_test | SettingsProvider defaults and saved after restart | values kept | |
| 33 | settings_test | Settings tab: profile/about, dark mode, saved dark mode, reminders off/on, week start | works as described | |
| 34 | settings_test | splash shows name, then next screen | next screen after 2 s | |
| 35 | small_screen_test | no overflow at 360 wide, light/dark, text 1.0/1.3 (4 tests) | no overflow errors | |

## Manual tests (on a phone)

| # | Feature | Steps | Expected result | Result |
|---|---|---|---|---|
| M1 | Add habit | Tap +, enter a name, pick a category and time, Save | Habit appears on Home, "Habit saved successfully" | |
| M2 | Validation | Tap Save with an empty name and no time | Red errors "Please enter a habit name" and "Please select a reminder time" | |
| M3 | Tick and untick | Tap a habit card, then tap again | Card turns green and is crossed out; second tap undoes it | |
| M4 | Streak | Tick a habit today (and on following days) | Flame count and header badge go up; skipping a full day resets it | |
| M5 | Edit | Swipe a card right, change the name/time, Update | Card shows the new values | |
| M6 | Delete | Swipe a card left, confirm Delete | Card is removed; Cancel keeps it | |
| M7 | Reminder | Add a habit with a time 2 minutes ahead, close the app | Notification "Time to complete your habit: ..." arrives | |
| M8 | Calendar colours | Open Calendar after ticking some/all habits | All done = green, some = yellow, none = grey | |
| M9 | Progress chart | Open Progress | Cards show totals; today's bar matches today's percentage | |
| M10 | Login | Log in with a valid account; try a wrong password | Opens Home; wrong password shows "Wrong email or password" | |
| M11 | Logout | Settings, Log out, confirm | Login screen shows; reminders stop | |
| M12 | User-wise data | Log in as user A, add habits, log out, log in as B | B does not see A's habits | |
| M13 | Dark mode | Settings, turn on Dark mode, visit every tab, close and reopen the app | Every screen dark and readable; setting kept | |
