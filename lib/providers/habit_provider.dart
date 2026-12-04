import 'package:flutter/foundation.dart';
import '../models/habit.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import '../utils/streak_calculator.dart';

/// Completed and total habit counts for one day.
typedef DayProgress = ({int completed, int total});

/// Holds the logged-in user's habits and habit logs for every screen.
/// Logs are read from the database once (in loadHabits) and kept in memory,
/// so scrolling the list never touches the database.
class HabitProvider extends ChangeNotifier {
  HabitProvider({
    DatabaseHelper? db,
    NotificationService? notifications,
    String? userId,
    bool remindersEnabled = true,
  }) : _db = db ?? DatabaseHelper.instance,
       _notifications = notifications ?? NotificationService.instance,
       _userId = userId,
       _remindersEnabled = remindersEnabled;

  final DatabaseHelper _db;
  final NotificationService _notifications; // daily reminders

  /// Firebase uid of the logged-in user, or null when nobody is logged in.
  String? _userId;
  String? get userId => _userId;

  /// False when "Daily reminders" is switched off in Settings.
  bool _remindersEnabled;

  /// Turns all reminders off (cancels them) or on (schedules them again
  /// for this user's habits). Called by the Settings switch.
  Future<void> setRemindersEnabled(bool on) async {
    _remindersEnabled = on;
    if (on) {
      await syncReminders();
    } else {
      await _notifications.cancelAllReminders();
    }
  }

  List<Habit> _habits = [];

  /// Cache of habit_logs: date ("yyyy-MM-dd") -> ids of habits done that day.
  Map<String, Set<int>> _logsByDate = {};

  /// Streaks worked out from the cache after every change.
  int _streak = 0; // days in a row with at least one habit done
  Map<int, int> _currentStreaks = {}; // habit id -> current streak
  Map<int, int> _longestStreaks = {}; // habit id -> longest streak

  bool _isLoading = false;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _isLoading;

  String get _today => toDateKey(DateTime.now());

  // ---------------- Today ----------------

  /// Number of habits.
  int get totalCount => _habits.length;

  /// Number of habits ticked today.
  int get completedTodayCount => progressForDate(DateTime.now()).completed;

  /// Whether the habit with [habitId] is ticked today.
  bool isCompletedToday(int? habitId) =>
      habitId != null && (_logsByDate[_today]?.contains(habitId) ?? false);

  /// Percentage (0-100) of habits completed today.
  double get todayPercent => completionPercentForDate(DateTime.now());

  // ---------------- Streaks ----------------

  /// Days in a row with at least one habit done (header badge).
  int get streak => _streak;

  /// Longest run of days with at least one habit done.
  int get bestStreak => longestStreak(_datesWithAnyHabitDone());

  /// Current streak of one habit.
  int getCurrentStreak(int? habitId) => _currentStreaks[habitId] ?? 0;

  /// The highest current streak of any habit (0 when there are none).
  int get bestCurrentStreak =>
      _currentStreaks.values.fold(0, (best, days) => days > best ? days : best);

  /// Longest streak ever of one habit.
  int getLongestStreak(int? habitId) => _longestStreaks[habitId] ?? 0;

  // ---------------- Any date (used by the Calendar tab) ----------------

  /// Whether [habitId] was completed on [date].
  bool isCompletedOn(int? habitId, DateTime date) =>
      habitId != null &&
      (_logsByDate[toDateKey(date)]?.contains(habitId) ?? false);

  /// Completed and total habits for [date] (only counts existing habits).
  DayProgress progressForDate(DateTime date) {
    final done = _logsByDate[toDateKey(date)] ?? const <int>{};
    final completed = _habits.where((h) => done.contains(h.id)).length;
    return (completed: completed, total: _habits.length);
  }

  /// How many habits were completed on each date, e.g. {"2026-12-04": 2}.
  /// Built from the habit_logs cache (logs grouped by date); only counts
  /// habits that still exist. Dates with nothing completed are left out.
  Map<String, int> get completedCountsByDate {
    final habitIds = _habits.map((h) => h.id).toSet();
    final counts = <String, int>{};
    for (final entry in _logsByDate.entries) {
      final count = entry.value.where(habitIds.contains).length;
      if (count > 0) counts[entry.key] = count;
    }
    return counts;
  }

  /// Percentage (0-100) of habits completed on [date].
  double completionPercentForDate(DateTime date) {
    final p = progressForDate(date);
    return completionPercent(p.completed, p.total);
  }

  /// First day with a log entry (or today if nothing is logged yet).
  /// Null when there are no habits.
  DateTime? get firstTrackedDate {
    if (_habits.isEmpty) return null;
    final now = DateTime.now();
    var first = DateTime(now.year, now.month, now.day);
    for (final entry in _logsByDate.entries) {
      if (entry.value.isEmpty) continue;
      final d = DateTime.parse(entry.key);
      if (d.isBefore(first)) first = d;
    }
    return first;
  }

  // ---------------- Loading ----------------

  /// Called when someone logs in ([uid]) or logs out (null).
  Future<void> setUser(String? uid) async {
    if (uid == _userId) return; // same user, nothing to do
    final previous = _userId;
    _userId = uid;
    _clear(); // the next user must never see the old user's data
    // The old user's reminders must not fire for the new user.
    if (previous != null) await _notifications.cancelAllReminders();
    if (uid == null) return; // logged out
    await loadHabits();
    await syncReminders(); // the new user's reminders
  }

  /// Empties everything kept in memory.
  void _clear() {
    _habits = [];
    _logsByDate = {};
    _isLoading = false;
    _recalculateStreaks();
    notifyListeners();
  }

  /// Reads this user's habits (WHERE userId = uid) and their logs.
  Future<void> loadHabits() async {
    final uid = _userId;
    if (uid == null) {
      _clear(); // nobody logged in
      return;
    }
    _isLoading = true;
    notifyListeners();
    try {
      final habits = await _db.getHabits(uid);
      final allLogs = await _db.getCompletedLogsByDate();
      // Another user logged in while we were reading: drop these results.
      if (uid != _userId) return;
      _habits = habits;
      _keepOwnLogs(allLogs);
    } finally {
      if (uid == _userId) _isLoading = false;
      notifyListeners();
    }
  }

  /// Reads everything again from the database (used by pull-to-refresh).
  Future<void> reload() => loadHabits();

  /// Reads the logs into the cache and works out the streaks again.
  Future<void> _loadLogs() async {
    final uid = _userId;
    final allLogs = await _db.getCompletedLogsByDate();
    if (uid != _userId) return; // user changed meanwhile
    _keepOwnLogs(allLogs);
  }

  /// habit_logs holds every user's logs. Keep only the logs of this user's
  /// habits, so Calendar, Progress and streaks never count anyone else's.
  void _keepOwnLogs(Map<String, Set<int>> allLogs) {
    final myHabitIds = _habits.map((h) => h.id).toSet();
    _logsByDate = {};
    allLogs.forEach((date, habitIds) {
      final mine = habitIds.where(myHabitIds.contains).toSet();
      if (mine.isNotEmpty) _logsByDate[date] = mine;
    });
    _recalculateStreaks();
  }

  // ---------------- Changes ----------------

  /// Saves a new habit for the logged-in user, reloads the list and
  /// schedules its reminder.
  Future<void> addHabit(Habit habit) async {
    final uid = _userId;
    if (uid == null) throw StateError('Please log in first.');
    // Always save it under the logged-in user's uid.
    final mine = Habit.fromMap({...habit.toMap(), 'userId': uid});
    final id = await _db.insertHabit(mine);
    await loadHabits();
    // The saved copy has its new id, which is also the notification id.
    await _scheduleReminder(Habit.fromMap({...mine.toMap(), 'id': id}));
  }

  /// Saves changes to a habit, reloads the list and moves its reminder
  /// to the (maybe new) time.
  Future<void> updateHabit(Habit habit) async {
    await _db.updateHabit(habit);
    await loadHabits();
    if (habit.id != null) await _notifications.cancelReminder(habit.id!);
    await _scheduleReminder(habit);
  }

  /// Schedules the reminder of every habit of this user again.
  /// Called after login (and so also on app start when still logged in).
  Future<void> syncReminders() async {
    if (!_remindersEnabled) return; // switched off in Settings
    final uid = _userId;
    for (final habit in List.of(_habits)) {
      if (uid != _userId) return; // logged out meanwhile: stop
      await _notifications.scheduleDailyReminder(habit);
    }
  }

  /// Asks for exact alarms (only if needed), then schedules the reminder.
  Future<void> _scheduleReminder(Habit habit) async {
    if (!_remindersEnabled) return; // switched off in Settings
    await _notifications.requestExactAlarmPermission();
    await _notifications.scheduleDailyReminder(habit);
  }

  /// Deletes a habit and its history (deleteHabit also removes its logs).
  Future<void> deleteHabit(Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    // Remove it from the screen right away (a swiped card must disappear
    // at once), then delete it from the database and reload.
    _habits.removeWhere((h) => h.id == id);
    notifyListeners();
    await _notifications.cancelReminder(id); // no more reminders for it
    try {
      await _db.deleteHabit(id);
    } finally {
      await loadHabits();
    }
  }

  /// Ticks [habit] for today, or unticks it if it is already ticked.
  /// The database never gets two logs for the same habit on the same day.
  Future<void> toggleToday(Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    final today = _today;
    final wasDone = isCompletedToday(id);

    // 1. Update the screen straight away so the tap feels instant.
    final doneToday = _logsByDate.putIfAbsent(today, () => <int>{});
    if (wasDone) {
      doneToday.remove(id);
    } else {
      doneToday.add(id);
    }
    _recalculateStreaks();
    notifyListeners();

    try {
      // 2. Save it. addLog does nothing if today's log already exists.
      if (wasDone) {
        await _db.removeLog(id, today);
      } else {
        await _db.addLog(id, today);
      }
    } finally {
      // 3. Reload the logs so the screen matches what was really saved
      //    (this also undoes step 1 if saving failed).
      await _loadLogs();
      notifyListeners();
    }
  }

  // ---------------- Helpers ----------------

  /// Dates on which at least one habit was done.
  List<String> _datesWithAnyHabitDone() => [
    for (final e in _logsByDate.entries)
      if (e.value.isNotEmpty) e.key,
  ];

  /// Dates on which the habit with [habitId] was done.
  List<String> _datesForHabit(int habitId) => [
    for (final e in _logsByDate.entries)
      if (e.value.contains(habitId)) e.key,
  ];

  /// Works out every streak from the cached logs.
  void _recalculateStreaks() {
    final now = DateTime.now();
    _streak = currentStreak(_datesWithAnyHabitDone(), now);
    _currentStreaks = {};
    _longestStreaks = {};
    for (final habit in _habits) {
      final id = habit.id;
      if (id == null) continue;
      final dates = _datesForHabit(id);
      _currentStreaks[id] = currentStreak(dates, now);
      _longestStreaks[id] = longestStreak(dates);
    }
  }

  /// Percentage (0-100) of [total] habits that were [completed].
  /// Returns 0 when there are no habits instead of dividing by zero.
  static double completionPercent(int completed, int total) =>
      total <= 0 ? 0 : completed * 100 / total;
}
