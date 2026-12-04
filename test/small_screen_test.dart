import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/main.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/services/auth_service.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/test_settings.dart';
import 'helpers/fake_database.dart';

/// The Add Habit illustration floats forever, so pumpAndSettle would never
/// finish. Pump a fixed amount of time instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A narrow phone (360 wide) with large system text, like the screenshot
/// where "Good Evening" broke into "Evenin / g".
void main() {
  for (final dark in [false, true]) {
    for (final textScale in [1.0, 1.3]) {
      final mode = dark ? 'dark' : 'light';
      testWidgets(
        'no overflow on a small phone, $mode, text scale $textScale',
        (tester) async {
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final habits = HabitProvider(
            userId: 'local_user',
            db: FakeDatabaseHelper(habits: threeHabits()),
          );
          final settings = await testSettings({'darkMode': dark});
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: settings),
                Provider<AuthService>.value(
                  value: FakeAuthService(uid: 'local_user'),
                ),
                ChangeNotifierProvider.value(value: habits..loadHabits()),
              ],
              child: const MyApp(showSplash: false),
            ),
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Home');
          expect(find.textContaining('Good'), findsOneWidget);

          await tester.tap(find.text('Calendar'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Calendar');

          await tester.tap(find.text('Progress'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Progress');

          await tester.tap(find.byIcon(Icons.settings_outlined));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Settings');
          await tester.drag(find.text('Week starts on'), const Offset(0, -400));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Settings scrolled');

          await tester.tap(find.text('Home'));
          await settle(tester);
          await tester.tap(find.byTooltip('Add habit'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'Add Habit');
          expect(find.text('Add Habit'), findsOneWidget);
        },
      );
    }
  }
}
