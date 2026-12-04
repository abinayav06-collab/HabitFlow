import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/main.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/services/auth_service.dart';
import 'package:intern/services/database_helper.dart';
import 'package:intern/widgets/habit_card.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/test_settings.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('calendar tab shows legend, habits and follows Home ticks', (
    tester,
  ) async {
    // In-memory database (sqflite isn't available in tests).
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    try {
      // The app no longer adds demo habits, so add them here for the test.
      final provider = HabitProvider(userId: 'local_user');
      await DatabaseHelper.instance.seedDemoHabitsIfEmpty('local_user');
      final settings = await testSettings();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            Provider<AuthService>.value(
              value: FakeAuthService(uid: 'local_user'),
            ),
            ChangeNotifierProvider.value(value: provider..loadHabits()),
          ],
          child: const MyApp(showSplash: false),
        ),
      );
      await settle(tester);

      // Provider: today 2 of 5 (demo data).
      expect(provider.progressForDate(DateTime.now()), (
        completed: 2,
        total: 5,
      ));

      // Open the Calendar tab.
      await tester.tap(find.text('Calendar'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Habit Calendar'), findsOneWidget);
      expect(find.text('All done'), findsOneWidget);
      expect(find.text('Some done'), findsOneWidget);
      expect(find.text('None done'), findsOneWidget);
      expect(find.text('2 of 5 habits completed'), findsOneWidget);
      // Only the habits completed today are listed (the first two).
      expect(find.text('Drink 8 glasses of water'), findsOneWidget);
      expect(find.text('Morning walk'), findsNothing);
      expect(find.bySemanticsLabel('Completed'), findsNWidgets(2));

      // Tick a habit on Home -> calendar updates.
      await tester.tap(find.text('Home'));
      await settle(tester);
      // Tap the tick button (tapping the card itself opens Edit).
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(HabitCard, 'Morning walk'),
          matching: find.byType(TickButton),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Calendar'));
      await settle(tester);
      expect(find.text('3 of 5 habits completed'), findsOneWidget);
      expect(find.text('Morning walk'), findsOneWidget);
    } finally {
      semantics.dispose();
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
