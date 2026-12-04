import 'package:intern/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A SettingsProvider backed by fake in-memory shared_preferences.
/// [saved] are options "saved earlier", e.g. {'darkMode': true}.
Future<SettingsProvider> testSettings([Map<String, Object> saved = const {}]) {
  SharedPreferences.setMockInitialValues(saved);
  return SettingsProvider.load();
}
