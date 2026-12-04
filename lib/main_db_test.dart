// TEMPORARY database test. Run on the Android emulator with:
//   flutter run -t lib/main_db_test.dart
// Results are printed to the console with debugPrint.
import 'package:flutter/material.dart';
import 'models/habit.dart';
import 'models/habit_log.dart';
import 'services/database_helper.dart';

// A separate user, so test habits don't show up in the real app (user1).
const testUser = 'db_test_user';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseHelper.instance;

  debugPrint('=== DB TEST START ===');
  if (DatabaseHelper.isInMemory) {
    debugPrint('WARNING: not using sqflite here. Run on the Android emulator.');
  }

  // 1. Insert one sample habit.
  final habitId = await db.insertHabit(
    Habit(
      name: 'Drink Water',
      category: 'Health',
      reminderTime: '08:30',
      userId: testUser,
    ),
  );
  debugPrint('Inserted habit with id: $habitId');

  // 2. Insert one log for today.
  final today = DatabaseHelper.dateKey(DateTime.now());
  final logId = await db.insertLog(HabitLog(habitId: habitId, date: today));
  debugPrint('Inserted log with id: $logId');

  // 3. Read the habits back.
  final habits = await db.getHabits(testUser);
  debugPrint('Habits for $testUser: ${habits.length}');
  for (final h in habits) {
    debugPrint(
      '  ${h.id} | ${h.name} | ${h.category} | ${h.reminderTime} | '
      '${h.createdAt}',
    );
  }

  // 4. Read the logs back.
  final logs = await db.getLogsForHabit(habitId);
  debugPrint('Logs for habit $habitId: $logs');
  final todayLogs = await db.getLogsForDate(today);
  debugPrint('Logs on $today: ${todayLogs.length}');

  debugPrint('=== DB TEST END ===');

  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Database test: see the console')),
      ),
    ),
  );
}
