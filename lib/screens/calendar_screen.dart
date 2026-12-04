import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/habit_icons.dart';
import '../utils/streak_calculator.dart'; // toDateKey
import '../widgets/streak_badge.dart';

/// How a day is coloured on the calendar.
enum DayStatus { untracked, none, partial, complete }

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Colour status for [day]: green when all habits were completed, yellow
/// when some were, grey when none were.
/// [counts] comes from HabitProvider.completedCountsByDate.
/// Days before tracking started, or in the future, get no colour.
DayStatus dayStatusFor(
  HabitProvider provider,
  Map<String, int> counts,
  DateTime day,
) {
  final date = _dateOnly(day);
  final first = provider.firstTrackedDate;
  if (first == null ||
      date.isBefore(first) ||
      date.isAfter(_dateOnly(DateTime.now()))) {
    return DayStatus.untracked;
  }
  final total = provider.totalCount;
  if (total == 0) return DayStatus.untracked;
  final completed = counts[toDateKey(date)] ?? 0;
  if (completed >= total) return DayStatus.complete;
  if (completed > 0) return DayStatus.partial;
  return DayStatus.none;
}

Color? _statusColor(BuildContext context, DayStatus s) => switch (s) {
  DayStatus.complete => AppTheme.dayComplete,
  DayStatus.partial => AppTheme.dayPartial,
  DayStatus.none => AppTheme.dayMissedOf(context),
  DayStatus.untracked => null,
};

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _today;
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _today = _dateOnly(DateTime.now());
    _focusedDay = _today;
    _selectedDay = _today;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    // Completed habits per date, worked out once for the whole month.
    final counts = provider.completedCountsByDate;
    // Habits completed on the tapped day.
    final doneOnSelectedDay = provider.habits
        .where((h) => provider.isCompletedOn(h.id, _selectedDay))
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header(streak: provider.streak)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            sliver: SliverList.list(
              children: [
                _buildCalendarCard(provider, counts),
                const SizedBox(height: 20),
                _DaySummary(
                  date: _selectedDay,
                  status: dayStatusFor(provider, counts, _selectedDay),
                  progress: provider.progressForDate(_selectedDay),
                ),
                const SizedBox(height: 14),
                if (provider.habits.isEmpty)
                  const _EmptyMessage(
                    'No habits yet. Add one from the Home tab.',
                  )
                else if (doneOnSelectedDay.isEmpty)
                  const _EmptyMessage('No habits completed on this day.')
                else
                  for (final habit in doneOnSelectedDay) ...[
                    _DayHabitTile(habit: habit),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(HabitProvider provider, Map<String, int> counts) {
    Widget cell(DateTime day, _CellKind kind) {
      final status = kind == _CellKind.outside || kind == _CellKind.disabled
          ? DayStatus.untracked
          : dayStatusFor(provider, counts, day);
      return _DayCell(
        day: day,
        kind: kind,
        dotColor: _statusColor(context, status),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowOf(context),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          TableCalendar<void>(
            firstDay: DateTime(_today.year - 2, 1, 1),
            // Future dates can't be selected (and can't be swiped to).
            lastDay: _today,
            focusedDay: _focusedDay,
            currentDay: _today,
            // Monday or Sunday, from the Settings tab.
            startingDayOfWeek:
                context.watch<SettingsProvider>().weekStartsOnMonday
                ? StartingDayOfWeek.monday
                : StartingDayOfWeek.sunday,
            availableGestures: AvailableGestures.horizontalSwipe,
            availableCalendarFormats: const {CalendarFormat.month: 'Month'},
            rowHeight: 58,
            daysOfWeekHeight: 32,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            enabledDayPredicate: (day) => !_dateOnly(day).isAfter(_today),
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = _dateOnly(selected);
                _focusedDay = focused;
              });
            },
            // Arrows or a sideways swipe move between months.
            onPageChanged: (focused) => _focusedDay = focused,
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              headerPadding: const EdgeInsets.symmetric(vertical: 12),
              titleTextStyle: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.textOf(context),
              ),
              leftChevronPadding: EdgeInsets.zero,
              rightChevronPadding: EdgeInsets.zero,
              leftChevronMargin: const EdgeInsets.only(left: 4),
              rightChevronMargin: const EdgeInsets.only(right: 4),
              leftChevronIcon: const _ChevronBox(Icons.chevron_left_rounded),
              rightChevronIcon: const _ChevronBox(Icons.chevron_right_rounded),
            ),
            calendarBuilders: CalendarBuilders(
              dowBuilder: (context, day) {
                final label = const [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ][day.weekday - 1];
                return Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: day.weekday == DateTime.sunday
                          ? AppTheme.secondary
                          : AppTheme.mutedOf(context),
                    ),
                  ),
                );
              },
              defaultBuilder: (context, day, _) => cell(day, _CellKind.normal),
              todayBuilder: (context, day, _) => cell(day, _CellKind.today),
              selectedBuilder: (context, day, _) =>
                  cell(day, _CellKind.selected),
              outsideBuilder: (context, day, _) => cell(day, _CellKind.outside),
              disabledBuilder: (context, day, _) =>
                  cell(day, _CellKind.disabled),
            ),
          ),
          const SizedBox(height: 8),
          const _Legend(),
        ],
      ),
    );
  }
}

// ---------------- Header ----------------

class _Header extends StatelessWidget {
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _CurvedBottomClipper(),
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 20, 52),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Streak badge on its own row, so the title has full width.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: StreakBadge(days: streak),
                ),
                const SizedBox(height: 14),
                // Title and icon on one line that shrinks to fit.
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Habit Calendar',
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Track your daily habit progress',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 32)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + 12,
        size.width,
        size.height - 32,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _ChevronBox extends StatelessWidget {
  const _ChevronBox(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppTheme.softOf(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppTheme.textOf(context), size: 26),
    );
  }
}

// ---------------- Day cell ----------------

enum _CellKind { normal, today, selected, outside, disabled }

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.kind, this.dotColor});

  final DateTime day;
  final _CellKind kind;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final selected = kind == _CellKind.selected;
    final today = kind == _CellKind.today;
    final faded = kind == _CellKind.outside || kind == _CellKind.disabled;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppTheme.secondary : null,
            border: today
                ? Border.all(color: AppTheme.primary, width: 2)
                : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.secondary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: faded ? FontWeight.w500 : FontWeight.w700,
              color: selected
                  ? AppTheme.cardOf(context)
                  : faded
                  ? AppTheme.dayDisabledOf(context)
                  : AppTheme.textOf(context),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor ?? Colors.transparent,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

// ---------------- Legend ----------------

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: AppTheme.mutedOf(context)),
        ),
      ],
    );

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 6,
      children: [
        item(AppTheme.dayComplete, 'All done'),
        item(AppTheme.dayPartial, 'Some done'),
        item(AppTheme.dayMissedOf(context), 'None done'),
      ],
    );
  }
}

// ---------------- Selected day summary ----------------

class _DaySummary extends StatelessWidget {
  const _DaySummary({
    required this.date,
    required this.status,
    required this.progress,
  });

  final DateTime date;
  final DayStatus status;
  final DayProgress progress;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final color =
        _statusColor(context, status) ?? AppTheme.dayMissedOf(context);
    final title =
        '${_weekdays[date.weekday - 1]}, ${date.day} '
        '${_months[date.month - 1]} ${date.year}';
    final subtitle = status == DayStatus.untracked
        ? 'Not tracked yet'
        : '${progress.completed} of ${progress.total} habits completed';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.cardOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.event_available_rounded, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textOf(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.mutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          if (status != DayStatus.untracked)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${progress.completed} / ${progress.total}',
                    style: TextStyle(
                      color: AppTheme.cardOf(context),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (status == DayStatus.complete) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.check_rounded,
                      color: AppTheme.cardOf(context),
                      size: 18,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------- Habit list for the selected day ----------------

/// A habit that was completed on the selected day.
class _DayHabitTile extends StatelessWidget {
  const _DayHabitTile({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final visual = visualForHabit(habit.category, habit.name);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowOf(context),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: visual.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(visual.icon, color: visual.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textOf(context),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 15,
                      color: AppTheme.mutedOf(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      habit.reminderTime,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.mutedOf(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Green tick: completed that day.
          Semantics(
            container: true,
            label: 'Completed',
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.dayComplete,
              ),
              child: Icon(
                Icons.check_rounded,
                color: AppTheme.cardOf(context),
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey message shown instead of the habit list.
class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: AppTheme.mutedOf(context)),
      ),
    );
  }
}
