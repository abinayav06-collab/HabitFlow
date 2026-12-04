import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/models/habit.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/screens/home_screen.dart';
import 'package:intern/utils/app_theme.dart';
import 'package:intern/widgets/habit_card.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_database.dart';

/// Simple widget tests with fake data (no real database, no Firebase).
void main() {
  testWidgets('habit card shows the habit name and its reminder time', (
    tester,
  ) async {
    final habit = Habit(
      id: 1,
      name: 'Drink water',
      reminderTime: '08:30',
      userId: 'test_user',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: HabitCard(habit: habit, completed: false, onToggle: () {}),
        ),
      ),
    );

    expect(find.text('Drink water'), findsOneWidget);
    expect(find.textContaining('08:30'), findsOneWidget);
  });

  testWidgets('Home shows the empty state when there are no habits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // A fake database with no habits.
    final provider = HabitProvider(
      userId: 'test_user',
      db: FakeDatabaseHelper(),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider..loadHabits(),
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    // The streak badge animates forever, so pump a fixed time.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(
      find.text('No habits yet. Tap + to add your first habit.'),
      findsOneWidget,
    );
  });
}
