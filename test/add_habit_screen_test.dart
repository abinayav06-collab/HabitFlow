import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/screens/add_habit_screen.dart';
import 'package:intern/utils/app_theme.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_database.dart';

/// The illustration floats forever, so pumpAndSettle would never finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<FakeDatabaseHelper> pumpAddHabit(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final db = FakeDatabaseHelper(habits: threeHabits());
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => HabitProvider(userId: 'local_user', db: db)..loadHabits(),
      child: MaterialApp(theme: AppTheme.light, home: const AddHabitScreen()),
    ),
  );
  await settle(tester);
  return db;
}

void main() {
  group('Add Habit screen', () {
    testWidgets('empty form shows both red errors', (tester) async {
      final db = await pumpAddHabit(tester);

      await tester.tap(find.text('Save Habit'));
      await settle(tester);

      expect(find.text('Please enter a habit name'), findsOneWidget);
      expect(find.text('Please select a reminder time'), findsOneWidget);
      expect(db.insertCalls, 0);
    });

    testWidgets('spaces-only name is treated as empty', (tester) async {
      await pumpAddHabit(tester);

      await tester.enterText(find.byType(TextFormField), '    ');
      await tester.tap(find.text('Save Habit'));
      await settle(tester);

      expect(find.text('Please enter a habit name'), findsOneWidget);
    });

    testWidgets('missing reminder time shows an error', (tester) async {
      final db = await pumpAddHabit(tester);

      await tester.enterText(find.byType(TextFormField), 'Stretch');
      await tester.tap(find.text('Save Habit'));
      await settle(tester);

      expect(find.text('Please enter a habit name'), findsNothing);
      expect(find.text('Please select a reminder time'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing); // shown under the field
      expect(db.insertCalls, 0);
    });

    testWidgets('picking a category fills an empty name', (tester) async {
      await pumpAddHabit(tester);

      await tester.tap(find.byTooltip('Workout'));
      await settle(tester);

      expect(find.text('Workout'), findsWidgets);
    });
  });
}
