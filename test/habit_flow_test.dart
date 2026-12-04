import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/main.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/services/auth_service.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/test_settings.dart';

/// The Add Habit illustration floats forever, so pumpAndSettle would never
/// finish. Pump a fixed amount of time instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('home starts empty, add habit page opens, saves and returns', (
    tester,
  ) async {
    // Use the in-memory database (sqflite isn't available in tests).
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    try {
      final settings = await testSettings();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            Provider<AuthService>.value(
              value: FakeAuthService(uid: 'local_user'),
            ),
            ChangeNotifierProvider(
              create: (_) => HabitProvider(userId: 'local_user')..loadHabits(),
            ),
          ],
          child: const MyApp(showSplash: false),
        ),
      );
      await settle(tester);

      // Home starts empty (no demo habits any more).
      expect(
        find.text('No habits yet. Tap + to add your first habit.'),
        findsOneWidget,
      );

      // Tap + : the full Add Habit page must render, not a blank page.
      await tester.tap(find.byTooltip('Add habit'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Add Habit'), findsOneWidget);
      expect(find.text('Habit name'), findsOneWidget);
      expect(find.text('Choose a category'), findsOneWidget);
      expect(find.text('Pick reminder time'), findsOneWidget);

      // Fill in a name, pick a time, save.
      await tester.enterText(find.byType(TextFormField), 'Stretch');
      await tester.ensureVisible(find.text('Pick reminder time'));
      await tester.tap(find.text('Pick reminder time'));
      await settle(tester);
      await tester.tap(find.text('OK'));
      await settle(tester);

      await tester.tap(find.text('Save Habit'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Habit saved successfully'), findsOneWidget);

      // Save goes back to Home by itself, and the new habit shows up.
      await settle(tester);
      expect(find.text('Add Habit'), findsNothing);
      expect(find.text('Stretch'), findsOneWidget);
      expect(find.textContaining('0 of 1'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
