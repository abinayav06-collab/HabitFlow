import 'package:flutter_test/flutter_test.dart';
import 'package:intern/utils/streak_calculator.dart';

/// Unit tests for lib/utils/streak_calculator.dart (plain Dart, no database).
void main() {
  // A fixed "today" so the tests give the same result on any day.
  final today = DateTime(2026, 12, 10, 15, 30); // 10 Dec 2026, 3:30 pm

  /// "yyyy-MM-dd" for the day [n] days before today.
  String daysAgo(int n) =>
      toDateKey(DateTime(today.year, today.month, today.day - n));

  group('currentStreak', () {
    test('no records gives 0', () {
      expect(currentStreak([], today), 0);
    });

    test('only today ticked gives 1', () {
      expect(currentStreak([daysAgo(0)], today), 1);
    });

    test('three days in a row ending today gives 3', () {
      expect(currentStreak([daysAgo(2), daysAgo(1), daysAgo(0)], today), 3);
    });

    test('a missed day in the middle stops the streak', () {
      // Done today and yesterday, missed 2 days ago, done 3 days ago.
      expect(currentStreak([daysAgo(3), daysAgo(1), daysAgo(0)], today), 2);
    });

    test('today not ticked but yesterday ticked keeps the streak alive', () {
      expect(currentStreak([daysAgo(2), daysAgo(1)], today), 2);
    });

    test('last tick more than one day ago resets to 0', () {
      expect(currentStreak([daysAgo(4), daysAgo(3), daysAgo(2)], today), 0);
    });

    test('duplicate dates count once', () {
      expect(
        currentStreak([daysAgo(1), daysAgo(0), daysAgo(0), daysAgo(1)], today),
        2,
      );
    });

    test('unsorted dates give the same result', () {
      expect(currentStreak([daysAgo(0), daysAgo(2), daysAgo(1)], today), 3);
    });

    test('the date change at midnight', () {
      final dates = ['2026-12-08', '2026-12-09', '2026-12-10'];
      // One minute before midnight on 10 Dec: today is ticked.
      expect(currentStreak(dates, DateTime(2026, 12, 10, 23, 59)), 3);
      // Just after midnight it is 11 Dec, not ticked yet: still alive.
      expect(currentStreak(dates, DateTime(2026, 12, 11, 0, 0)), 3);
      // A whole day missed (now 12 Dec): the streak resets.
      expect(currentStreak(dates, DateTime(2026, 12, 12, 0, 1)), 0);
    });
  });

  group('longestStreak', () {
    test('no records gives 0', () {
      expect(longestStreak([]), 0);
    });

    test('one day gives 1', () {
      expect(longestStreak(['2026-12-01']), 1);
    });

    test('duplicates and unsorted dates are handled', () {
      expect(
        longestStreak(['2026-12-03', '2026-12-01', '2026-12-02', '2026-12-02']),
        3,
      );
    });

    test('longest streak can differ from the current streak', () {
      final dates = [
        // An old run of 4 days...
        daysAgo(10), daysAgo(9), daysAgo(8), daysAgo(7),
        // ...a gap, then the current run of 2 days.
        daysAgo(1), daysAgo(0),
      ];
      expect(longestStreak(dates), 4);
      expect(currentStreak(dates, today), 2);
    });
  });
}
