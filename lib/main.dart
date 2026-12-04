import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/habit_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'utils/app_theme.dart';

/// Lets code outside the widget tree (the notification tap) change screens.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase first (reads android/app/google-services.json), then reminders.
  await Firebase.initializeApp();
  await NotificationService.instance.init(onTap: _openHome);

  final auth = AuthService();
  final habits = HabitProvider();

  // Login, logout and "still logged in" on app start all arrive here.
  // HabitProvider then loads (or clears) that user's habits and reminders.
  auth.userIdChanges().listen(habits.setUser);

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>.value(value: auth),
        ChangeNotifierProvider<HabitProvider>.value(value: habits),
      ],
      child: const MyApp(),
    ),
  );

  // Ask for the notification permission (Android 13+).
  await NotificationService.instance.requestPermission();
}

/// Tapping a reminder: close any open page and start again from the
/// AuthGate, which shows the Home tab (or Login if logged out).
void _openHome() {
  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const AuthGate()),
    (_) => false,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Daily Habit and Streak Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}

/// Picks the first screen: Home when someone is logged in, else Login.
/// Firebase remembers the login, so after closing and reopening the app
/// a logged-in user goes straight to Home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return StreamBuilder<String?>(
      stream: auth.userIdChanges(),
      builder: (context, snapshot) {
        // Still finding out whether someone is logged in.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            ),
          );
        }
        final uid = snapshot.data;
        if (uid == null) return LoginScreen(authService: auth);
        // A new key per user, so every tab starts fresh after a switch.
        return MainScreen(key: ValueKey(uid));
      },
    );
  }
}
