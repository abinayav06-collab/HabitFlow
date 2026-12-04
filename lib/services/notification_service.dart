import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';
import '../utils/time_utils.dart';

/// Daily habit reminders. Use the single shared copy:
/// NotificationService.instance
///
/// Reminders only work on Android. On other platforms (and in tests, where
/// init() is never called) every method quietly does nothing.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false; // true after init() succeeded

  static const _channelId = 'habit_reminders';
  static const _channelName = 'Habit Reminders';
  static const _channelDescription = 'Daily reminders for your habits';

  /// Id used by showTestNotification. Habit ids start at 1, so 0 is free.
  static const _testNotificationId = 0;

  /// How every reminder looks on Android.
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The Android-only part of the plugin (permissions, channels).
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Sets up timezones, the plugin and the "Habit Reminders" channel.
  /// [onTap] runs when the user taps a notification while the app is open
  /// or in the background.
  Future<void> init({VoidCallback? onTap}) async {
    if (!_isAndroid || _ready) return;
    try {
      // 1. Timezones, so "08:30" means 08:30 on the phone's own clock.
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (e) {
        debugPrint('NotificationService: unknown timezone, using UTC ($e)');
      }

      // 2. The plugin. '@mipmap/ic_launcher' is the app icon.
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (_) => onTap?.call(),
      );

      // 3. The channel (shown in the phone's notification settings).
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService.init failed: $e');
    }
  }

  /// Asks for the notification permission (Android 13 and above).
  /// Older Android versions allow notifications without asking.
  Future<void> requestPermission() async {
    if (!_ready) return;
    try {
      await _android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('NotificationService.requestPermission failed: $e');
    }
  }

  /// Asks for "Alarms & reminders" (exact alarms) if it isn't allowed yet.
  /// On Android 14+ this opens a settings page. Without it, reminders still
  /// arrive, but Android may deliver them a few minutes late.
  Future<void> requestExactAlarmPermission() async {
    if (!_ready) return;
    try {
      final allowed = await _android?.canScheduleExactNotifications() ?? true;
      if (!allowed) await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('NotificationService.requestExactAlarmPermission: $e');
    }
  }

  /// Schedules a notification every day at [habit]'s reminder time.
  /// The habit id is the notification id, so scheduling again replaces it.
  Future<void> scheduleDailyReminder(Habit habit) async {
    final id = habit.id;
    if (!_ready || id == null) return;

    final time = parseReminderTime(habit.reminderTime);
    if (time == null) {
      await cancelReminder(id); // no reminder time set
      return;
    }

    try {
      // Next time the clock shows hour:minute (today, or else tomorrow).
      final now = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      if (!next.isAfter(now)) {
        next = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + 1,
          time.hour,
          time.minute,
        );
      }

      // Exact timing if the user allowed it, otherwise "about then".
      final exact = await _android?.canScheduleExactNotifications() ?? false;

      await _plugin.zonedSchedule(
        id: id,
        title: 'Habit Reminder',
        body: 'Time to complete your habit: ${habit.name}',
        scheduledDate: next,
        notificationDetails: _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        // Repeat every day at the same time.
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('NotificationService: could not schedule habit $id: $e');
    }
  }

  /// Stops the daily reminder of the habit with [habitId].
  Future<void> cancelReminder(int habitId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: habitId);
    } catch (e) {
      debugPrint('NotificationService: could not cancel $habitId: $e');
    }
  }

  /// Stops every scheduled reminder (used when the user logs out).
  Future<void> cancelAllReminders() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('NotificationService: could not cancel all: $e');
    }
  }

  /// Shows one notification right now. Only used for testing.
  Future<void> showTestNotification() async {
    if (!_ready) return;
    await _plugin.show(
      id: _testNotificationId,
      title: 'Habit Reminder',
      body: 'Test notification: reminders are working!',
      notificationDetails: _details,
    );
  }
}
