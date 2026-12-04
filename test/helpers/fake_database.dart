import 'package:intern/models/habit.dart';
import 'package:intern/services/database_helper.dart';

/// In-memory stand-in for [DatabaseHelper], so tests need no sqflite,
/// emulator or real database. Only the methods HabitProvider uses are
/// implemented; anything else throws via noSuchMethod.
class FakeDatabaseHelper implements DatabaseHelper {
  FakeDatabaseHelper({List<Habit>? habits, Map<String, Set<int>>? logs})
    : habits = habits ?? [],
      logs = logs ?? {};

  final List<Habit> habits;

  /// date key -> ids of habits completed that day.
  final Map<String, Set<int>> logs;

  int insertCalls = 0;

  @override
  Future<void> seedDemoHabitsIfEmpty(String userId) async {}

  @override
  Future<List<Habit>> getHabits(String userId) async =>
      habits.where((h) => h.userId == userId).toList();

  @override
  Future<int> insertHabit(Habit habit) async {
    insertCalls++;
    final id = habits.length + 1;
    // Copy every field (including category and createdAt) with the new id.
    habits.add(Habit.fromMap({...habit.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<Map<String, Set<int>>> getCompletedLogsByDate() async => {
    for (final e in logs.entries) e.key: {...e.value},
  };

  @override
  Future<void> addLog(int habitId, String date) async {
    logs.putIfAbsent(date, () => <int>{}).add(habitId);
  }

  @override
  Future<void> removeLog(int habitId, String date) async {
    logs[date]?.remove(habitId);
  }

  @override
  Future<int> updateHabit(Habit habit) async {
    final i = habits.indexWhere((h) => h.id == habit.id);
    if (i == -1) return 0;
    habits[i] = habit;
    return 1;
  }

  @override
  Future<int> deleteHabit(int id) async {
    final before = habits.length;
    habits.removeWhere((h) => h.id == id);
    for (final day in logs.values) {
      day.remove(id); // its logs go too
    }
    return before - habits.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Date key for [daysAgo] days before today, e.g. "2026-11-23".
String daysAgoKey(int daysAgo) {
  final now = DateTime.now();
  return DatabaseHelper.dateKey(
    DateTime(now.year, now.month, now.day - daysAgo),
  );
}

/// Three simple habits with ids 1, 2 and 3.
List<Habit> threeHabits() => [
  Habit(
    id: 1,
    name: 'Drink water',
    reminderTime: '8:00 AM',
    userId: 'local_user',
  ),
  Habit(
    id: 2,
    name: 'Read 10 pages',
    reminderTime: '9:00 PM',
    userId: 'local_user',
  ),
  Habit(
    id: 3,
    name: 'Morning walk',
    reminderTime: '6:30 AM',
    userId: 'local_user',
  ),
];
