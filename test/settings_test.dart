import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/main.dart';
import 'package:intern/models/habit.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/providers/settings_provider.dart';
import 'package:intern/screens/splash_screen.dart';
import 'package:intern/services/auth_service.dart';
import 'package:intern/services/notification_service.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/fake_database.dart';
import 'helpers/test_settings.dart';

/// Counts reminder calls instead of talking to Android.
class FakeNotifications implements NotificationService {
  final scheduled = <int?>[];
  int cancelAllCalls = 0;

  @override
  Future<void> scheduleDailyReminder(Habit habit) async =>
      scheduled.add(habit.id);

  @override
  Future<void> cancelAllReminders() async => cancelAllCalls++;

  @override
  Future<void> requestExactAlarmPermission() async {}

  @override
  Future<void> cancelReminder(int habitId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('SettingsProvider', () {
    test('defaults: light, reminders on, week starts Monday', () async {
      final s = await testSettings();
      expect(s.darkMode, isFalse);
      expect(s.remindersEnabled, isTrue);
      expect(s.weekStartsOnMonday, isTrue);
    });

    test('options are saved and read back after a restart', () async {
      final s = await testSettings();
      await s.setDarkMode(true);
      await s.setRemindersEnabled(false);
      await s.setWeekStartsOnMonday(false);

      // "Restart": load again from the same stored values.
      final again = await SettingsProvider.load();
      expect(again.darkMode, isTrue);
      expect(again.remindersEnabled, isFalse);
      expect(again.weekStartsOnMonday, isFalse);
    });
  });

  group('Settings tab', () {
    late FakeNotifications notifications;
    late SettingsProvider settings;

    Future<void> pumpApp(
      WidgetTester tester, {
      Map<String, Object> saved = const {},
    }) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      notifications = FakeNotifications();
      settings = await testSettings(saved);
      final auth = FakeAuthService(uid: 'uid-ana@mail.com')..name = 'Ana';
      final habits = HabitProvider(
        userId: 'local_user',
        db: FakeDatabaseHelper(habits: threeHabits()),
        notifications: notifications,
        remindersEnabled: settings.remindersEnabled,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            Provider<AuthService>.value(value: auth),
            ChangeNotifierProvider.value(value: habits..loadHabits()),
          ],
          child: const MyApp(showSplash: false),
        ),
      );
      await settle(tester);
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await settle(tester);
    }

    Brightness appBrightness(WidgetTester tester) =>
        Theme.of(tester.element(find.text('Dark mode'))).brightness;

    testWidgets('shows profile, about and the Home header has no logout', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('ana@mail.com'), findsOneWidget);
      expect(find.text('Version 1.0.0'), findsOneWidget);
      expect(
        find.text('Built during the SamCore Solution internship'),
        findsOneWidget,
      );
      expect(find.byTooltip('Log out'), findsNothing);
    });

    testWidgets('dark mode switch changes the theme and is saved', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(appBrightness(tester), Brightness.light);

      await tester.tap(find.text('Dark mode'));
      await settle(tester);
      expect(appBrightness(tester), Brightness.dark);
      expect(settings.darkMode, isTrue);
      expect((await SettingsProvider.load()).darkMode, isTrue);
    });

    testWidgets('saved dark mode is used from the first screen', (
      tester,
    ) async {
      await pumpApp(tester, saved: {'darkMode': true});
      expect(appBrightness(tester), Brightness.dark);
    });

    testWidgets('reminders off cancels all, on schedules them again', (
      tester,
    ) async {
      await pumpApp(tester);
      notifications.scheduled.clear();

      await tester.tap(find.text('Daily reminders'));
      await settle(tester);
      expect(settings.remindersEnabled, isFalse);
      expect(notifications.cancelAllCalls, 1);
      expect(find.text('All reminders are off'), findsOneWidget);

      await tester.tap(find.text('Daily reminders'));
      await settle(tester);
      expect(settings.remindersEnabled, isTrue);
      expect(notifications.scheduled, hasLength(3)); // one per habit
    });

    testWidgets('week start moves the first Calendar column', (tester) async {
      await pumpApp(tester);
      double xOf(String day) => tester.getCenter(find.text(day)).dx;

      await tester.tap(find.text('Calendar'));
      await settle(tester);
      expect(xOf('Mon'), lessThan(xOf('Sun'))); // Monday first

      await tester.tap(find.text('Settings').last);
      await settle(tester);
      await tester.tap(find.text('Sunday'));
      await settle(tester);
      expect(settings.weekStartsOnMonday, isFalse);

      await tester.tap(find.text('Calendar'));
      await settle(tester);
      expect(xOf('Sun'), lessThan(xOf('Mon'))); // Sunday first
    });
  });

  testWidgets('splash shows the name, then opens the next screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(next: Scaffold(body: Text('Next screen'))),
      ),
    );
    expect(find.text('Habit Tracker'), findsOneWidget);
    expect(find.text('Build habits. Keep your streak.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(SplashScreen.duration);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Next screen'), findsOneWidget);
    expect(find.text('Habit Tracker'), findsNothing);
  });
}
