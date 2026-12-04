/// One row of the `habit_logs` table: was a habit done on a given day?
class HabitLog {
  final int? id; // null until saved in the database
  final int habitId; // which habit this log belongs to
  final String date; // "yyyy-MM-dd", e.g. "2026-12-04"
  final int completed; // 1 means done

  HabitLog({
    this.id,
    required this.habitId,
    required this.date,
    this.completed = 1,
  });

  /// True when the habit was done on [date].
  bool get isDone => completed == 1;

  /// Converts the log into a map for sqflite.
  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'habitId': habitId,
    'date': date,
    'completed': completed,
  };

  /// Builds a log from a database row.
  factory HabitLog.fromMap(Map<String, dynamic> map) => HabitLog(
    id: map['id'] as int?,
    habitId: map['habitId'] as int,
    date: map['date'] as String,
    completed: map['completed'] as int,
  );

  @override
  String toString() =>
      'HabitLog(id: $id, habitId: $habitId, date: $date, completed: $completed)';
}
