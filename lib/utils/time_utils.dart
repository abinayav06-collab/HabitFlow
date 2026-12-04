// Plain Dart (no Flutter), so it is easy to unit test.

/// Reads a saved reminder time such as "8:30 AM", "8:30 PM" or "20:30".
/// Returns null if the text isn't a time (for example "" = no reminder).
({int hour, int minute})? parseReminderTime(String text) {
  final match = RegExp(r'(\d{1,2}):(\d{2})\s*([AaPp][Mm])?').firstMatch(text);
  if (match == null) return null;

  var hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  final amPm = match[3]?.toUpperCase();
  if (amPm == 'PM' && hour < 12) hour += 12; // 8 PM -> 20
  if (amPm == 'AM' && hour == 12) hour = 0; // 12 AM -> 0

  if (hour > 23 || minute > 59) return null;
  return (hour: hour, minute: minute);
}
