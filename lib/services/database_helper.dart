import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';

/// Opens "habits.db" and does all reads and writes.
/// Use the single shared copy: DatabaseHelper.instance
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  /// Bump this when the table layout changes (see _upgradeDB).
  static const _dbVersion = 2;

  /// sqflite only works on Android, iOS and macOS. On web, Windows and Linux
  /// habits are kept in memory instead (they last until the app is closed).
  static bool get _useMemory =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  /// True when data is only kept in memory (not saved to habits.db).
  static bool get isInMemory => _useMemory;

  final List<Habit> _memoryHabits = [];
  final List<HabitLog> _memoryLogs = [];
  int _nextId = 1;
  int _nextLogId = 1;

  /// Date key used in habit_logs, e.g. "2026-11-25".
  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<Database> get database async {
    _database ??= await _initDB('habits.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final path = join(await getDatabasesPath(), fileName);
    return openDatabase(
      path,
      version: _dbVersion,
      // Turn on foreign keys so ON DELETE CASCADE works.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  /// Runs once, the first time the database file is created.
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'General',
        reminderTime TEXT,
        createdAt TEXT NOT NULL,
        userId TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE habit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habitId INTEGER NOT NULL,
        date TEXT NOT NULL,
        completed INTEGER NOT NULL,
        FOREIGN KEY (habitId) REFERENCES habits(id) ON DELETE CASCADE
      )''');
    await _createLogIndex(db);
  }

  /// Runs when an older habits.db (version 1) is opened.
  /// Adds the new columns and the index, keeping existing data.
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE habits ADD COLUMN category TEXT NOT NULL DEFAULT 'General'",
      );
      await db.execute(
        "ALTER TABLE habits ADD COLUMN createdAt TEXT NOT NULL DEFAULT ''",
      );
      await _createLogIndex(db);
    }
  }

  /// Makes "find logs for this habit on this date" fast.
  Future<void> _createLogIndex(Database db) => db.execute(
    'CREATE INDEX IF NOT EXISTS idx_habit_logs_habit_date '
    'ON habit_logs(habitId, date)',
  );

  // ---------------- habits ----------------

  /// Saves a new habit and returns its new id.
  Future<int> insertHabit(Habit habit) async {
    if (_useMemory) {
      final id = _nextId++;
      _memoryHabits.add(Habit.fromMap({...habit.toMap(), 'id': id}));
      return id;
    }
    final db = await database;
    return db.insert('habits', habit.toMap());
  }

  /// How many demo habits were done N days ago (index = days ago).
  /// 5 = all (green), 0 = none (grey), anything between = some (yellow).
  /// Today (index 0) is 2 of 5; the 0 at index 5 keeps the streak at 5 days.
  static const _demoHistory = [
    2, 5, 3, 5, 1, 0, 5, 4, 5, 0, 2, //  0-10 days ago
    5, 5, 3, 0, 1, 5, 4, 0, 5, 3, //   11-20 days ago
  ];

  /// Adds 5 demo habits when [userId] has none, so the app isn't empty on
  /// first launch, plus 3 weeks of logs so the calendar shows colours.
  Future<void> seedDemoHabitsIfEmpty(String userId) async {
    if ((await getHabits(userId)).isNotEmpty) return;

    const demo = [
      ('Drink 8 glasses of water', 'Health', '8:00 AM'),
      ('Read 10 pages', 'Study', '9:00 PM'),
      ('Morning walk', 'Fitness', '6:30 AM'),
      ('Meditate for 10 minutes', 'Mind', '7:00 AM'),
      ('Sleep before 11 PM', 'Health', '10:30 PM'),
    ];
    final ids = <int>[];
    for (final (name, category, time) in demo) {
      ids.add(
        await insertHabit(
          Habit(
            name: name,
            category: category,
            reminderTime: time,
            userId: userId,
          ),
        ),
      );
    }

    final now = DateTime.now();
    for (var daysAgo = 0; daysAgo < _demoHistory.length; daysAgo++) {
      final date = dateKey(DateTime(now.year, now.month, now.day - daysAgo));
      for (final id in ids.take(_demoHistory[daysAgo])) {
        await addLog(id, date);
      }
    }
  }

  /// All habits that belong to [userId].
  Future<List<Habit>> getHabits(String userId) async {
    if (_useMemory) {
      return _memoryHabits.where((h) => h.userId == userId).toList();
    }
    final db = await database;
    final rows = await db.query(
      'habits',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    return rows.map((r) => Habit.fromMap(r)).toList();
  }

  /// Saves changes to an existing habit. Returns rows changed (0 or 1).
  Future<int> updateHabit(Habit habit) async {
    if (_useMemory) {
      final i = _memoryHabits.indexWhere((h) => h.id == habit.id);
      if (i == -1) return 0;
      _memoryHabits[i] = habit;
      return 1;
    }
    final db = await database;
    return db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  /// Deletes a habit and all of its logs. Returns habits deleted (0 or 1).
  Future<int> deleteHabit(int id) async {
    if (_useMemory) {
      final before = _memoryHabits.length;
      _memoryHabits.removeWhere((h) => h.id == id);
      _memoryLogs.removeWhere((l) => l.habitId == id);
      return before - _memoryHabits.length;
    }
    final db = await database;
    // ON DELETE CASCADE also removes the logs; deleting them here as well
    // makes sure they go even if foreign keys were ever switched off.
    return db.transaction((txn) async {
      await txn.delete('habit_logs', where: 'habitId = ?', whereArgs: [id]);
      return txn.delete('habits', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ---------------- habit_logs ----------------

  /// Saves a log row and returns its new id.
  Future<int> insertLog(HabitLog log) async {
    if (_useMemory) {
      final id = _nextLogId++;
      _memoryLogs.add(HabitLog.fromMap({...log.toMap(), 'id': id}));
      return id;
    }
    final db = await database;
    return db.insert('habit_logs', log.toMap());
  }

  /// Deletes the log(s) of [habitId] on [date]. Returns rows deleted.
  Future<int> deleteLog(int habitId, String date) async {
    if (_useMemory) {
      final before = _memoryLogs.length;
      _memoryLogs.removeWhere((l) => l.habitId == habitId && l.date == date);
      return before - _memoryLogs.length;
    }
    final db = await database;
    return db.delete(
      'habit_logs',
      where: 'habitId = ? AND date = ?',
      whereArgs: [habitId, date],
    );
  }

  /// Every log of one habit, oldest date first.
  Future<List<HabitLog>> getLogsForHabit(int habitId) async {
    if (_useMemory) {
      return _memoryLogs.where((l) => l.habitId == habitId).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    }
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'date',
    );
    return rows.map((r) => HabitLog.fromMap(r)).toList();
  }

  /// Every log on one date ("yyyy-MM-dd").
  Future<List<HabitLog>> getLogsForDate(String date) async {
    if (_useMemory) {
      return _memoryLogs.where((l) => l.date == date).toList();
    }
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      where: 'date = ?',
      whereArgs: [date],
    );
    return rows.map((r) => HabitLog.fromMap(r)).toList();
  }

  /// Ids of habits marked completed on [date] (see [dateKey]).
  Future<Set<int>> getCompletedHabitIds(String date) async {
    final logs = await getLogsForDate(date);
    return logs.where((l) => l.isDone).map((l) => l.habitId).toSet();
  }

  /// Marks [habitId] as completed on [date]. Does nothing if already logged.
  Future<void> addLog(int habitId, String date) async {
    final existing = await getLogsForDate(date);
    if (existing.any((l) => l.habitId == habitId)) return;
    await insertLog(HabitLog(habitId: habitId, date: date));
  }

  /// Removes the completion of [habitId] on [date].
  Future<void> removeLog(int habitId, String date) async {
    await deleteLog(habitId, date);
  }

  /// Every distinct date on which at least one habit was completed.
  Future<Set<String>> getCompletedDates() async {
    if (_useMemory) {
      return _memoryLogs.where((l) => l.isDone).map((l) => l.date).toSet();
    }
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT date FROM habit_logs WHERE completed = 1',
    );
    return rows.map((r) => r['date'] as String).toSet();
  }

  /// All completed logs grouped by date: {"2026-11-25": {1, 2}, ...}.
  Future<Map<String, Set<int>>> getCompletedLogsByDate() async {
    final result = <String, Set<int>>{};
    if (_useMemory) {
      for (final l in _memoryLogs.where((l) => l.isDone)) {
        result.putIfAbsent(l.date, () => <int>{}).add(l.habitId);
      }
      return result;
    }
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      columns: ['habitId', 'date'],
      where: 'completed = 1',
    );
    for (final r in rows) {
      result
          .putIfAbsent(r['date'] as String, () => <int>{})
          .add(r['habitId'] as int);
    }
    return result;
  }
}
