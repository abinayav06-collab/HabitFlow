import 'package:flutter/material.dart';
import 'app_theme.dart';

/// One category tile on the Add Habit screen.
class HabitCategory {
  const HabitCategory(this.label, this.icon, this.color);
  final String label; // also saved in the database as habit.category
  final IconData icon;
  final Color color;
}

/// The categories shown on the Add Habit screen.
const habitCategories = [
  HabitCategory('Drink water', Icons.water_drop, Color(0xFF3FA9F5)),
  HabitCategory('Read a book', Icons.menu_book, Color(0xFFFF7A7A)),
  HabitCategory('Workout', Icons.fitness_center, Color(0xFF00A896)),
  HabitCategory('Sleep early', Icons.bedtime, Color(0xFFFFB020)),
  HabitCategory('Meditate', Icons.self_improvement, Color(0xFF8E7CF0)),
  HabitCategory('Go for a run', Icons.directions_run, Color(0xFF2EC4B6)),
];

/// Icon and colour for a habit: from its saved category when it has one,
/// otherwise guessed from words in its name.
({IconData icon, Color color}) visualForHabit(String category, String name) {
  for (final c in habitCategories) {
    if (c.label == category) return (icon: c.icon, color: c.color);
  }
  return habitVisual(name);
}

/// Picks an icon and colour for a habit from words in its name, since the
/// habits table doesn't store an icon.
({IconData icon, Color color}) habitVisual(String name) {
  final n = name.toLowerCase();
  if (n.contains('water') || n.contains('drink')) {
    return (icon: Icons.water_drop_rounded, color: AppTheme.primaryDark);
  }
  if (n.contains('read') || n.contains('book') || n.contains('page')) {
    return (icon: Icons.menu_book_rounded, color: AppTheme.success);
  }
  if (n.contains('walk') || n.contains('run') || n.contains('jog')) {
    return (icon: Icons.directions_run_rounded, color: AppTheme.success);
  }
  if (n.contains('meditat') || n.contains('yoga') || n.contains('breath')) {
    return (icon: Icons.self_improvement_rounded, color: AppTheme.primary);
  }
  if (n.contains('sleep') || n.contains('bed')) {
    return (icon: Icons.bedtime_rounded, color: AppTheme.gold);
  }
  if (n.contains('journal') || n.contains('write')) {
    return (icon: Icons.edit_rounded, color: AppTheme.secondary);
  }
  if (n.contains('workout') ||
      n.contains('gym') ||
      n.contains('exercise') ||
      n.contains('stretch')) {
    return (icon: Icons.fitness_center_rounded, color: AppTheme.secondary);
  }
  return (icon: Icons.auto_awesome_rounded, color: AppTheme.primary);
}
