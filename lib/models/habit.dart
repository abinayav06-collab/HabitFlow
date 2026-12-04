/// One habit the user wants to track, stored in the `habits` table.
class Habit {
  final int? id; // null until the habit is saved in the database
  final String name;
  final String category; // e.g. "Health", "Study"; "General" if not chosen

  /// Reminder time, e.g. "08:30". An empty string means "no reminder".
  /// (Kept as a non-null String so the existing screens can show it directly.)
  final String reminderTime;

  final String createdAt; // ISO date-time, e.g. "2026-12-04T09:15:00.000"
  final String userId;

  Habit({
    this.id,
    required this.name,
    this.category = 'General',
    this.reminderTime = '',
    String? createdAt,
    required this.userId,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  /// True when a reminder time was set.
  bool get hasReminder => reminderTime.isNotEmpty;

  /// Converts the habit into a map for sqflite.
  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'category': category,
    // Save "no reminder" as NULL in the database.
    'reminderTime': hasReminder ? reminderTime : null,
    'createdAt': createdAt,
    'userId': userId,
  };

  /// Builds a habit from a database row.
  factory Habit.fromMap(Map<String, dynamic> map) => Habit(
    id: map['id'] as int?,
    name: map['name'] as String,
    category: (map['category'] as String?) ?? 'General',
    reminderTime: (map['reminderTime'] as String?) ?? '',
    createdAt: map['createdAt'] as String?,
    userId: map['userId'] as String,
  );
}
