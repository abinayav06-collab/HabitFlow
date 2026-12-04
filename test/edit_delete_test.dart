import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/screens/home_screen.dart';
import 'package:intern/utils/app_theme.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_database.dart';

/// The Add Habit illustration floats forever, so pumpAndSettle would never
/// finish. Pump a fixed amount of time instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<FakeDatabaseHelper> pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final db = FakeDatabaseHelper(habits: threeHabits());
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => HabitProvider(userId: 'local_user', db: db)..loadHabits(),
      child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    ),
  );
  await settle(tester);
  return db;
}

void main() {
  testWidgets('swipe left, Cancel keeps the habit, Delete removes it', (
    tester,
  ) async {
    final db = await pumpHome(tester);

    await tester.drag(find.text('Morning walk'), const Offset(-500, 0));
    await settle(tester);
    expect(find.text('Delete this habit?'), findsOneWidget);
    expect(find.text('Its history will also be removed.'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Morning walk'), findsOneWidget);
    expect(db.habits.length, 3);

    await tester.drag(find.text('Morning walk'), const Offset(-500, 0));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Morning walk'), findsNothing);
    expect(db.habits.length, 2);
  });

  testWidgets('tapping a card ticks it (and does not open Edit)', (
    tester,
  ) async {
    final db = await pumpHome(tester);

    await tester.tap(find.text('Morning walk'));
    await settle(tester);
    expect(find.text('Edit Habit'), findsNothing);
    expect(db.logs[daysAgoKey(0)], {3}); // ticked today

    await tester.tap(find.text('Morning walk'));
    await settle(tester);
    expect(db.logs[daysAgoKey(0)], isEmpty); // tapped again: unticked
  });

  testWidgets('swipe right to edit; Update saves the change', (tester) async {
    final db = await pumpHome(tester);

    await tester.drag(find.text('Read 10 pages'), const Offset(500, 0));
    await settle(tester);
    expect(find.text('Edit Habit'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('9:00 PM'), findsOneWidget); // time is pre-filled

    await tester.enterText(find.byType(TextFormField), 'Read 20 pages');
    await tester.tap(find.text('Update'));
    await settle(tester);

    expect(find.text('Edit Habit'), findsNothing); // back on Home
    expect(find.text('Read 20 pages'), findsOneWidget);
    expect(db.habits.length, 3); // updated, not added
    expect(db.insertCalls, 0);
  });

  testWidgets('swipe right opens edit and keeps the card', (tester) async {
    await pumpHome(tester);

    await tester.drag(find.text('Drink water'), const Offset(500, 0));
    await settle(tester);
    expect(find.text('Edit Habit'), findsOneWidget);
  });
}
