import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/main.dart';
import 'package:intern/models/habit.dart';
import 'package:intern/providers/habit_provider.dart';
import 'package:intern/screens/signup_screen.dart';
import 'package:intern/services/auth_service.dart';
import 'package:intern/utils/app_theme.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/test_settings.dart';
import 'helpers/fake_database.dart';

/// Habit 1 belongs to user A, habit 2 to user B. Both were done today,
/// and A's habit also yesterday.
FakeDatabaseHelper twoUsersDb() => FakeDatabaseHelper(
  habits: [
    Habit(id: 1, name: 'A drinks water', reminderTime: '8:00 AM', userId: 'A'),
    Habit(id: 2, name: 'B reads a book', reminderTime: '9:00 PM', userId: 'B'),
  ],
  logs: {
    daysAgoKey(0): {1, 2},
    daysAgoKey(1): {1},
  },
);

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('User-wise data in HabitProvider', () {
    test('each user sees only their own habits, logs and streaks', () async {
      final p = HabitProvider(db: twoUsersDb());

      await p.setUser('A');
      expect(p.habits.map((h) => h.name), ['A drinks water']);
      expect(p.streak, 2);
      expect(p.completedCountsByDate.values, everyElement(1));

      await p.setUser(null); // log out: nothing left in memory
      expect(p.habits, isEmpty);
      expect(p.streak, 0);
      expect(p.completedCountsByDate, isEmpty);

      await p.setUser('B');
      expect(p.habits.map((h) => h.name), ['B reads a book']);
      expect(p.streak, 1); // A's log from yesterday doesn't count
    });

    test('a new habit is saved under the logged-in uid', () async {
      final db = twoUsersDb();
      final p = HabitProvider(db: db);
      await p.setUser('B');
      await p.addHabit(Habit(name: 'Stretch', userId: 'someone-else'));
      expect(db.habits.last.userId, 'B');
      expect(p.totalCount, 2);
    });
  });

  group('AuthGate', () {
    Future<FakeAuthService> pumpApp(WidgetTester tester, {String? uid}) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final auth = FakeAuthService(uid: uid);
      final habits = HabitProvider(db: twoUsersDb());
      auth.userIdChanges().listen(habits.setUser); // same as main.dart
      final settings = await testSettings();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            Provider<AuthService>.value(value: auth),
            ChangeNotifierProvider.value(value: habits),
          ],
          child: const MyApp(showSplash: false),
        ),
      );
      await settle(tester);
      return auth;
    }

    testWidgets('logged out: Login shows; logging in opens Home', (
      tester,
    ) async {
      final auth = await pumpApp(tester);
      expect(find.text('Welcome back'), findsOneWidget);

      await auth.signIn(email: 'A', password: 'secret123');
      await settle(tester);
      expect(find.text('Welcome back'), findsNothing);
      expect(
        find.text('No habits yet. Tap + to add your first habit.'),
        findsOneWidget,
      ); // a new user has no habits
    });

    testWidgets('still logged in on start: Home with own habits only', (
      tester,
    ) async {
      await pumpApp(tester, uid: 'A');
      expect(find.text('Welcome back'), findsNothing);
      expect(find.text('A drinks water'), findsOneWidget);
      expect(find.text('B reads a book'), findsNothing);
    });

    testWidgets('logout asks first, then shows Login', (tester) async {
      final auth = await pumpApp(tester, uid: 'A');

      // Log out lives in the Settings tab now.
      await tester.tap(find.text('Settings'));
      await settle(tester);
      await tester.tap(find.text('Log out'));
      await settle(tester);
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await settle(tester);
      expect(auth.signOutCalls, 0);
      expect(find.text('Log out?'), findsNothing); // still logged in

      await tester.tap(find.text('Log out'));
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Log out'));
      await settle(tester);
      expect(auth.signOutCalls, 1);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('A drinks water'), findsNothing);
    });

    testWidgets('Forgot password sends a reset email', (tester) async {
      final auth = await pumpApp(tester);

      await tester.tap(find.text('Forgot password?'));
      await settle(tester);
      expect(find.textContaining('Type your email above'), findsOneWidget);
      expect(auth.resetEmails, isEmpty);

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'a@example.com',
      );
      await tester.tap(find.text('Forgot password?'));
      await settle(tester);
      expect(auth.resetEmails, ['a@example.com']);
      expect(find.textContaining('reset link is on its way'), findsOneWidget);
    });
  });

  group('Sign Up screen', () {
    Future<FakeAuthService> pumpSignup(WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = FakeAuthService();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SignupScreen(authService: auth),
        ),
      );
      return auth;
    }

    Future<void> fill(
      WidgetTester tester, {
      String name = 'Abi',
      String email = 'abi@example.com',
      String password = 'secret123',
      String confirm = 'secret123',
    }) async {
      await tester.enterText(find.byKey(const Key('nameField')), name);
      await tester.enterText(find.byKey(const Key('emailField')), email);
      await tester.enterText(find.byKey(const Key('passwordField')), password);
      await tester.enterText(find.byKey(const Key('confirmField')), confirm);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
      await tester.pump();
    }

    testWidgets('empty form shows every error', (tester) async {
      final auth = await pumpSignup(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
      await tester.pump();
      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(find.text('Please confirm your password'), findsOneWidget);
      expect(auth.signUpCalls, isEmpty);
    });

    testWidgets('bad email and mismatched passwords are rejected', (
      tester,
    ) async {
      final auth = await pumpSignup(tester);
      await fill(tester, email: 'abi.example.com', confirm: 'secret999');
      expect(find.text('Please enter a valid email'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(auth.signUpCalls, isEmpty);
    });

    testWidgets('a Firebase error is shown on screen', (tester) async {
      final auth = await pumpSignup(tester);
      auth.error = AuthException(
        AuthService.friendlyMessage('email-already-in-use'),
      );
      await fill(tester);
      await tester.pump();
      expect(
        find.text('This email is already registered. Try logging in.'),
        findsOneWidget,
      );
    });

    testWidgets('valid details sign up with the name', (tester) async {
      final auth = await pumpSignup(tester);
      await fill(tester);
      await tester.pump();
      expect(auth.signUpCalls.single.name, 'Abi');
      expect(auth.signUpCalls.single.email, 'abi@example.com');
    });
  });

  test('friendly messages for Firebase error codes', () {
    String m(String code) => AuthService.friendlyMessage(code);
    expect(m('wrong-password'), contains('Wrong password'));
    expect(m('invalid-credential'), contains('Wrong email or password'));
    expect(m('user-not-found'), 'No account found with this email.');
    expect(m('email-already-in-use'), contains('already registered'));
    expect(m('invalid-email'), contains('valid email'));
    expect(m('weak-password'), contains('at least 6 characters'));
    expect(m('network-request-failed'), contains('No internet'));
    expect(m('something-new'), contains('Something went wrong'));
  });
}
