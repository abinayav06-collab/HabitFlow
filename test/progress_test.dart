import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/screens/progress_screen.dart';
import 'package:intern/utils/app_theme.dart';
import 'package:intern/utils/time_utils.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_database.dart';

Future<HabitProvider> pumpProgress(
  WidgetTester tester,
  FakeDatabaseHelper db,
) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final provider = HabitProvider(userId: 'local_user', db: db);
  await provider.loadHabits();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(theme: AppTheme.light, home: const ProgressScreen()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  return provider;
}

void main() {
  group('Progress screen', () {
    testWidgets('shows an empty message with no habits', (tester) async {
      await pumpProgress(tester, FakeDatabaseHelper());
      expect(find.textContaining('No habits yet'), findsOneWidget);
      expect(find.text('Last 7 days'), findsNothing);
    });

    testWidgets('cards and chart follow a tick', (tester) async {
      final db = FakeDatabaseHelper(
        habits: threeHabits(),
        logs: {
          daysAgoKey(0): {1},
          daysAgoKey(1): {1, 2, 3},
        },
      );
      final provider = await pumpProgress(tester, db);

      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.text('Total habits'), findsOneWidget);
      expect(find.text('3'), findsOneWidget); // total habits
      expect(find.text('Today\n33%'), findsOneWidget); // 1 of 3
      expect(find.textContaining('\n100%'), findsOneWidget); // yesterday

      await provider.toggleToday(provider.habits[1]);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Today\n67%'), findsOneWidget); // 2 of 3
    });
  });

  test('bar colours: green at 100%, yellow partial, red low', () {
    expect(barColorFor(100), AppTheme.success);
    expect(barColorFor(66), AppTheme.gold);
    expect(barColorFor(20), isNot(AppTheme.gold));
  });

  test('completedCountsByDate counts only existing habits', () async {
    final p = HabitProvider(
      userId: 'local_user',
      db: FakeDatabaseHelper(
        habits: threeHabits(),
        logs: {
          daysAgoKey(0): {1, 2, 99}, // 99 was deleted
          daysAgoKey(1): {},
        },
      ),
    );
    await p.loadHabits();
    expect(p.completedCountsByDate, {daysAgoKey(0): 2});
  });

  test('parseReminderTime reads both 12h and 24h formats', () {
    expect(parseReminderTime('8:30 AM'), (hour: 8, minute: 30));
    expect(parseReminderTime('8:30 PM'), (hour: 20, minute: 30));
    expect(parseReminderTime('12:05 AM'), (hour: 0, minute: 5));
    expect(parseReminderTime('12:05 PM'), (hour: 12, minute: 5));
    expect(parseReminderTime('20:45'), (hour: 20, minute: 45));
    expect(parseReminderTime('8:30 PM'), (hour: 20, minute: 30));
    expect(parseReminderTime(''), isNull);
  });
}
