import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App options from the Settings tab, saved on the phone with
/// shared_preferences so they are remembered after closing the app.
///
/// Create it with `await SettingsProvider.load()` before runApp, so the
/// first screen already uses the saved options (e.g. dark mode).
class SettingsProvider extends ChangeNotifier {
  SettingsProvider._(this._prefs);

  final SharedPreferences _prefs;

  // Keys used inside shared_preferences.
  static const _darkModeKey = 'darkMode';
  static const _remindersKey = 'remindersEnabled';
  static const _mondayKey = 'weekStartsOnMonday';

  /// Reads the saved options from the phone.
  static Future<SettingsProvider> load() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsProvider._(prefs);
  }

  /// Dark theme on? (default: off)
  bool get darkMode => _prefs.getBool(_darkModeKey) ?? false;

  /// Daily habit reminders on? (default: on)
  bool get remindersEnabled => _prefs.getBool(_remindersKey) ?? true;

  /// Calendar weeks start on Monday? false means Sunday. (default: Monday)
  bool get weekStartsOnMonday => _prefs.getBool(_mondayKey) ?? true;

  Future<void> setDarkMode(bool value) => _save(_darkModeKey, value);

  Future<void> setRemindersEnabled(bool value) => _save(_remindersKey, value);

  Future<void> setWeekStartsOnMonday(bool value) => _save(_mondayKey, value);

  /// Saves one option and tells the screens to rebuild.
  Future<void> _save(String key, bool value) async {
    await _prefs.setBool(key, value);
    notifyListeners();
  }
}
