// Streak maths. Plain Dart only (no Flutter, no database), so these
// functions are easy to unit test.
//
// Dates are strings in "yyyy-MM-dd" format, e.g. "2026-12-04".
// Duplicates and unsorted lists are fine.

/// Turns a DateTime into "yyyy-MM-dd".
String toDateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The calendar day before [d]. Uses "day - 1" instead of subtracting
/// 24 hours, which can skip a day when the clocks change.
DateTime _previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

/// Days in a row, counting back from [today].
/// If today isn't ticked yet, counting starts from yesterday, so the
/// streak stays alive until the day is over. A missed day ends it.
int currentStreak(List<String> completedDates, DateTime today) {
  final done = completedDates.toSet(); // a Set removes duplicates

  var day = DateTime(today.year, today.month, today.day);
  if (!done.contains(toDateKey(day))) {
    day = _previousDay(day); // today not done yet: start from yesterday
  }

  var count = 0;
  while (done.contains(toDateKey(day))) {
    count++;
    day = _previousDay(day);
  }
  return count;
}

/// The longest run of days in a row, ever.
int longestStreak(List<String> completedDates) {
  // Remove duplicates, turn into dates, and sort oldest first.
  final days = completedDates.toSet().map(DateTime.parse).toList()..sort();

  var longest = 0;
  var run = 0;
  DateTime? previous;
  for (final day in days) {
    final dayAfterPrevious = previous == null
        ? null
        : DateTime(previous.year, previous.month, previous.day + 1);
    // Continue the run if this day follows the previous one, else restart.
    run = (day == dayAfterPrevious) ? run + 1 : 1;
    if (run > longest) longest = run;
    previous = day;
  }
  return longest;
}
