import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../utils/app_theme.dart';
import '../utils/habit_icons.dart';

/// One habit row on the Home screen: category icon, name, reminder time,
/// the habit's own streak and a round tick button.
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.completed,
    required this.onToggle,
    this.streak = 0,
    this.onTap,
  });

  final Habit habit;
  final bool completed; // ticked today? (card turns green)
  final VoidCallback onToggle; // tick button
  final int streak; // this habit's current streak in days
  final VoidCallback? onTap; // tapping the card itself (ticks it on Home)

  @override
  Widget build(BuildContext context) {
    // Same icon and colour as the category picked on Add Habit.
    final visual = visualForHabit(habit.category, habit.name);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: completed
            ? AppTheme.doneCardOf(context)
            : AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: completed
              ? AppTheme.success.withValues(alpha: 0.35)
              : AppTheme.borderOf(context),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowOf(context),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: (completed ? AppTheme.success : visual.color)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    visual.icon,
                    color: completed ? AppTheme.success : visual.color,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: completed
                              ? AppTheme.mutedOf(context)
                              : AppTheme.textOf(context),
                          decoration: completed
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: AppTheme.mutedOf(context),
                          decorationThickness: 2,
                        ),
                        child: Text(
                          habit.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 6),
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
                          // This habit's streak, e.g. "🔥 3".
                          if (streak > 0) ...[
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 16,
                              color: AppTheme.secondary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '$streak',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.secondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                TickButton(completed: completed, onTap: onToggle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round button that fills in with a tick when the habit is done.
class TickButton extends StatelessWidget {
  const TickButton({super.key, required this.completed, required this.onTap});
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: completed ? 'Mark as not done' : 'Mark as done',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: completed ? AppTheme.success : Colors.transparent,
            border: Border.all(
              color: completed ? AppTheme.success : AppTheme.primary,
              width: 2,
            ),
          ),
          child: AnimatedScale(
            scale: completed ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutBack,
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
