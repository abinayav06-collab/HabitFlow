import 'package:flutter/foundation.dart'; // kDebugMode (TEMP DEBUG)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart'; // TEMP DEBUG
import '../utils/app_theme.dart';
import '../widgets/habit_card.dart';
import '../widgets/streak_badge.dart';
import 'add_habit_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Opens Add Habit. It saves through HabitProvider, so the list
  /// here updates by itself when you come back.
  void _openAddHabit(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddHabitScreen()));
  }

  /// Opens the same screen in edit mode, filled in with [habit].
  void _openEditHabit(BuildContext context, Habit habit) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AddHabitScreen(habit: habit)));
  }

  /// Ticks or unticks [habit] for today.
  Future<void> _toggle(BuildContext context, Habit habit) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<HabitProvider>().toggleToday(habit);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update habit: $e')),
      );
    }
  }

  /// Asks before deleting. Returns true only if Delete was pressed.
  Future<bool> _confirmDelete(BuildContext context) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this habit?'),
        content: const Text('Its history will also be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return answer ?? false; // tapping outside the dialog counts as Cancel
  }

  /// Deletes [habit] and its logs, then says so.
  Future<void> _delete(BuildContext context, Habit habit) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<HabitProvider>().deleteHabit(habit);
      messenger.showSnackBar(
        SnackBar(content: Text('"${habit.name}" deleted')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not delete habit: $e')),
      );
    }
  }

  /// Swipe right = edit, swipe left = delete (after the dialog).
  Future<bool> _onSwipe(
    BuildContext context,
    Habit habit,
    DismissDirection direction,
  ) async {
    if (direction == DismissDirection.startToEnd) {
      _openEditHabit(context, habit);
      return false; // keep the card in the list
    }
    return _confirmDelete(context);
  }

  /// Asks first, then logs out. The AuthGate in main.dart then shows Login,
  /// and HabitProvider clears the habits and cancels the reminders.
  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthService>();
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Your habits stay saved on this phone. Log in again to see them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (sure != true) return; // Cancel, or tapped outside the dialog
    try {
      await auth.signOut();
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final habits = provider.habits;

    return Scaffold(
      floatingActionButton: _GradientFab(
        onPressed: () => _openAddHabit(context),
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: provider.reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                streak: provider.streak,
                onLogout: () => _logout(context),
              ),
            ),
            if (provider.isLoading && habits.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
              )
            else if (habits.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(),
              )
            else ...[
              SliverToBoxAdapter(
                child: _Summary(
                  completed: provider.completedTodayCount,
                  total: provider.totalCount,
                ),
              ),
              SliverPadding(
                // Bottom padding keeps the last card clear of the FAB.
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                sliver: SliverList.separated(
                  itemCount: habits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, i) {
                    final habit = habits[i];
                    final card = HabitCard(
                      habit: habit,
                      completed: provider.isCompletedToday(habit.id),
                      streak: provider.getCurrentStreak(habit.id),
                      onToggle: () => _toggle(context, habit),
                      // Tapping anywhere on the card ticks it too.
                      onTap: () => _toggle(context, habit),
                    );
                    return Dismissible(
                      key: ValueKey(habit.id),
                      // Shown when swiping right (edit).
                      background: const _SwipeBackground(
                        color: AppTheme.primary,
                        icon: Icons.edit_rounded,
                        label: 'Edit',
                        alignLeft: true,
                      ),
                      // Shown when swiping left (delete).
                      secondaryBackground: _SwipeBackground(
                        color: Colors.red.shade600,
                        icon: Icons.delete_rounded,
                        label: 'Delete',
                        alignLeft: false,
                      ),
                      confirmDismiss: (direction) =>
                          _onSwipe(context, habit, direction),
                      onDismissed: (_) => _delete(context, habit),
                      child: card,
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------- Header ----------------

class _Header extends StatelessWidget {
  const _Header({required this.streak, required this.onLogout});
  final int streak;
  final VoidCallback onLogout;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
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

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good Morning';
    if (now.hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date =
        '${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}';

    return ClipPath(
      clipper: _CurvedBottomClipper(),
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: Stack(
          children: [
            // Soft decorative circles
            Positioned(
              right: -40,
              top: -30,
              child: _Bubble(size: 160, opacity: 0.10),
            ),
            Positioned(
              left: -30,
              bottom: 10,
              child: _Bubble(size: 110, opacity: 0.08),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 12, 64),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: streak badge on the left, buttons on the right.
                    Row(
                      children: [
                        // Shrinks a little on narrow phones instead of
                        // pushing the buttons off screen.
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: StreakBadge(days: streak),
                          ),
                        ),
                        const Spacer(),
                        // TEMP DEBUG (Phase 4): remove this button after
                        // testing notifications.
                        if (kDebugMode)
                          IconButton(
                            tooltip: 'Send a test notification',
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                              color: Colors.white,
                            ),
                            onPressed: NotificationService
                                .instance
                                .showTestNotification,
                          ),
                        // TEMPORARY logout button (Phase 5B moves it to
                        // Settings).
                        IconButton(
                          tooltip: 'Log out',
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: Colors.white,
                          ),
                          onPressed: onLogout,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // One line that shrinks to fit, so the greeting never
                    // breaks in the middle of a word.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_greeting(now)} 👋',
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      date,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 40)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + 16,
        size.width,
        size.height - 40,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

// ---------------- Summary ----------------

class _Summary extends StatelessWidget {
  const _Summary({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;
    final allDone = total > 0 && completed == total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.textMuted,
                    ),
                    children: [
                      TextSpan(
                        text: '$completed of $total',
                        style: const TextStyle(
                          color: AppTheme.textDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const TextSpan(text: ' habits completed'),
                    ],
                  ),
                ),
              ),
              if (allDone)
                const Text(
                  '🎉 All done!',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: AppTheme.cardBorder,
                color: allDone ? AppTheme.success : AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Swipe background ----------------

/// Coloured strip behind a card while it is being swiped.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.label,
    required this.alignLeft,
  });

  final Color color;
  final IconData icon;
  final String label;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Empty state ----------------

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 20, 40, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.eco_rounded,
              size: 60,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No habits yet. Tap + to add your first habit.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              height: 1.4,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Gradient FAB ----------------

class _GradientFab extends StatelessWidget {
  const _GradientFab({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: AppTheme.buttonGradient,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.secondary.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: const Tooltip(
            message: 'Add habit',
            child: Icon(Icons.add_rounded, color: Colors.white, size: 34),
          ),
        ),
      ),
    );
  }
}
