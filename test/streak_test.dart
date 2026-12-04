import 'package:flutter_test/flutter_test.dart';
import 'package:intern/models/habit.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/utils/streak_calculator.dart';

import 'helpers/fake_database.dart';

/// Builds a provider over a fake database with habits 1-3 and a log for
/// habit 1 on each of the given [daysAgo] offsets.
Future<HabitProvider> providerWithLogsOn(List<int> daysAgo) async {
  final db = FakeDatabaseHelper(
    habits: threeHabits(),
    logs: {
      for (final d in daysAgo) daysAgoKey(d): {1},
    },
  );
  final provider = HabitProvider(userId: 'local_user', db: db);
  await provider.loadHabits();
  return provider;
}

void main() {
  group('Streaks in HabitProvider', () {
    test('no records gives a streak of 0', () async {
      final p = await providerWithLogsOn([]);
      expect(p.streak, 0);
      expect(p.bestStreak, 0);
      expect(p.getCurrentStreak(1), 0);
      expect(p.getLongestStreak(1), 0);
    });

    test('3 days in a row ending today gives 3', () async {
      final p = await providerWithLogsOn([0, 1, 2]);
      expect(p.streak, 3);
      expect(p.getCurrentStreak(1), 3);
      expect(p.getCurrentStreak(2), 0); // habit 2 was never done
    });

    test('a missed day in the middle stops the streak', () async {
      // done today and yesterday, missed 2 days ago, done 3-4 days ago
      final p = await providerWithLogsOn([0, 1, 3, 4]);
      expect(p.getCurrentStreak(1), 2);
    });

    test('today not ticked yet keeps the streak; ticking extends it', () async {
      final p = await providerWithLogsOn([1, 2, 3]);
      final habit1 = p.habits.first;
      expect(p.getCurrentStreak(1), 3);

      await p.toggleToday(habit1);
      expect(p.isCompletedToday(1), isTrue);
      expect(p.getCurrentStreak(1), 4);

      // Unticking goes back to 3, not 0.
      await p.toggleToday(habit1);
      expect(p.isCompletedToday(1), isFalse);
      expect(p.getCurrentStreak(1), 3);
    });

    test('streak is 0 when the last tick was 2+ days ago', () async {
      final p = await providerWithLogsOn([2, 3, 4]);
      expect(p.getCurrentStreak(1), 0);
      expect(p.getLongestStreak(1), 3);
    });

    test('longest streak vs current streak', () async {
      // Old 5-day run (10-14 days ago), current 2-day run.
      final p = await providerWithLogsOn([0, 1, 10, 11, 12, 13, 14]);
      expect(p.getCurrentStreak(1), 2);
      expect(p.getLongestStreak(1), 5);
      expect(p.bestStreak, 5);
    });
  });

  group('HabitProvider toggle, counts, edit and delete', () {
    test('ticking twice never leaves two logs for today', () async {
      final db = FakeDatabaseHelper(habits: threeHabits());
      final p = HabitProvider(userId: 'local_user', db: db);
      await p.loadHabits();

      await p.toggleToday(p.habits.first);
      expect(p.completedTodayCount, 1);
      expect(p.totalCount, 3);
      await p.toggleToday(p.habits.first);
      expect(p.completedTodayCount, 0);
      expect(db.logs[daysAgoKey(0)], isEmpty);
    });

    test('updateHabit and deleteHabit change the list', () async {
      final db = FakeDatabaseHelper(
        habits: threeHabits(),
        logs: {
          daysAgoKey(0): {1, 2},
        },
      );
      final p = HabitProvider(userId: 'local_user', db: db);
      await p.loadHabits();

      final first = p.habits.first;
      await p.updateHabit(
        Habit(
          id: first.id,
          name: 'Drink 2 litres',
          reminderTime: first.reminderTime,
          createdAt: first.createdAt,
          userId: first.userId,
        ),
      );
      expect(p.habits.first.name, 'Drink 2 litres');

      await p.deleteHabit(p.habits.first);
      expect(p.totalCount, 2);
      expect(p.completedTodayCount, 1); // only habit 2's tick is left
      expect(db.logs[daysAgoKey(0)], {2}); // habit 1's log is gone
    });
  });

  group('streak_calculator', () {
    final today = DateTime(2026, 3, 1);

    test('no records', () {
      expect(currentStreak([], today), 0);
      expect(longestStreak([]), 0);
    });

    test('a single day', () {
      expect(currentStreak(['2026-03-01'], today), 1);
      expect(longestStreak(['2026-03-01']), 1);
    });

    test('duplicate dates count once', () {
      final dates = ['2026-03-01', '2026-03-01', '2026-02-28'];
      expect(currentStreak(dates, today), 2);
      expect(longestStreak(dates), 2);
    });

    test('unsorted dates', () {
      final dates = ['2026-11-03', '2026-11-01', '2026-10-20', '2026-11-02'];
      expect(longestStreak(dates), 3);
    });

    test('counts across a month and a year boundary', () {
      expect(
        currentStreak(['2026-02-27', '2026-02-28', '2026-03-01'], today),
        3,
      );
      final newYear = ['2025-12-30', '2025-12-31', '2026-01-01'];
      expect(currentStreak(newYear, DateTime(2026, 1, 1, 23)), 3);
      expect(longestStreak(newYear), 3);
    });
  });
}
