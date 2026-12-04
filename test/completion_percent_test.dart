import 'package:flutter_test/flutter_test.dart';
import 'package:intern/providers/habit_provider.dart';

import 'helpers/fake_database.dart';

Future<HabitProvider> providerWithTodayDone(Set<int> doneToday) async {
  final db = FakeDatabaseHelper(
    habits: threeHabits(),
    logs: {daysAgoKey(0): doneToday},
  );
  final provider = HabitProvider(userId: 'local_user', db: db);
  await provider.loadHabits();
  return provider;
}

void main() {
  group('Daily completion percentage (HabitProvider)', () {
    test('3 of 3 is 100%', () async {
      final p = await providerWithTodayDone({1, 2, 3});
      expect(p.todayPercent, 100);
    });

    test('2 of 3 is 66.7%', () async {
      final p = await providerWithTodayDone({1, 2});
      expect(p.todayPercent, closeTo(66.67, 0.01));
    });

    test('1 of 3 is 33.3%', () async {
      final p = await providerWithTodayDone({3});
      expect(p.todayPercent, closeTo(33.33, 0.01));
    });

    test('0 of 3 is 0%', () async {
      final p = await providerWithTodayDone({});
      expect(p.todayPercent, 0);
    });

    test('zero habits gives 0% without dividing by zero', () async {
      final p = HabitProvider(userId: 'local_user', db: FakeDatabaseHelper());
      await p.loadHabits();
      expect(p.totalCount, 0);
      expect(p.todayPercent, 0);
      expect(p.todayPercent.isNaN, isFalse);
    });

    test('logs for deleted habits are not counted', () async {
      // Habit 99 no longer exists, so only habit 1 counts: 1 of 3.
      final p = await providerWithTodayDone({1, 99});
      expect(p.todayPercent, closeTo(33.33, 0.01));
    });

    test('percentage follows a tick on today', () async {
      final p = await providerWithTodayDone({1});
      await p.toggleToday(p.habits[1]); // habit 2
      expect(p.todayPercent, closeTo(66.67, 0.01));
    });
  });

  group('completionPercent helper', () {
    test('basic values', () {
      expect(HabitProvider.completionPercent(3, 3), 100);
      expect(HabitProvider.completionPercent(0, 5), 0);
      expect(HabitProvider.completionPercent(1, 4), 25);
    });

    test('zero total returns 0, not NaN or infinity', () {
      expect(HabitProvider.completionPercent(0, 0), 0);
      expect(HabitProvider.completionPercent(2, 0), 0);
    });
  });
}
