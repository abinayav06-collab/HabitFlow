import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern/screens/login_screen.dart';
import 'package:intern/services/auth_service.dart';
import 'package:intern/utils/app_theme.dart';

import 'helpers/fake_auth.dart';

Future<void> pumpLogin(
  WidgetTester tester,
  FakeAuthService auth, {
  VoidCallback? onLoggedIn,
}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: LoginScreen(authService: auth, onLoggedIn: onLoggedIn),
    ),
  );
}

Future<void> fillAndSubmit(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.byKey(const Key('emailField')), email);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
  await tester.tap(find.text('Log In'));
  await tester.pump();
}

void main() {
  group('Login screen', () {
    testWidgets('invalid email is rejected', (tester) async {
      final auth = FakeAuthService();
      await pumpLogin(tester, auth);

      await fillAndSubmit(tester, email: 'abinaya.com', password: 'secret123');

      expect(find.text('Please enter a valid email'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('short password is rejected', (tester) async {
      final auth = FakeAuthService();
      await pumpLogin(tester, auth);

      await fillAndSubmit(tester, email: 'user@example.com', password: '123');

      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(auth.calls, isEmpty);
    });

    testWidgets('empty fields show both errors', (tester) async {
      final auth = FakeAuthService();
      await pumpLogin(tester, auth);

      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('valid details sign in once', (tester) async {
      final auth = FakeAuthService();
      var loggedIn = false;
      await pumpLogin(tester, auth, onLoggedIn: () => loggedIn = true);

      await fillAndSubmit(
        tester,
        email: '  user@example.com ',
        password: 'secret123',
      );
      await tester.pump();

      expect(auth.calls, hasLength(1));
      expect(auth.calls.single.email, 'user@example.com');
      expect(loggedIn, isTrue);
    });

    testWidgets('auth error is shown on screen', (tester) async {
      final auth = FakeAuthService(
        error: const AuthException('Wrong email or password'),
      );
      var loggedIn = false;
      await pumpLogin(tester, auth, onLoggedIn: () => loggedIn = true);

      await fillAndSubmit(
        tester,
        email: 'user@example.com',
        password: 'secret123',
      );
      await tester.pump();

      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(loggedIn, isFalse);
    });
  });

  group('Login validators', () {
    test('email', () {
      expect(LoginScreen.validateEmail('a@b.co'), isNull);
      expect(LoginScreen.validateEmail(' a@b.co '), isNull);
      expect(LoginScreen.validateEmail(''), 'Please enter your email');
      expect(LoginScreen.validateEmail('a@b'), 'Please enter a valid email');
      expect(
        LoginScreen.validateEmail('a b@c.d'),
        'Please enter a valid email',
      );
    });

    test('password', () {
      expect(LoginScreen.validatePassword('123456'), isNull);
      expect(LoginScreen.validatePassword(''), 'Please enter your password');
      expect(
        LoginScreen.validatePassword('12345'),
        'Password must be at least 6 characters',
      );
    });
  });
}
