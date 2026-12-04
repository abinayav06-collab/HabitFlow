import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';

/// "Settings" tab: profile, dark mode, reminders, week start, about and
/// log out. Every switch is saved by SettingsProvider straight away.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Saves the switch, then cancels (off) or reschedules (on) reminders.
  Future<void> _setReminders(BuildContext context, bool on) async {
    final settings = context.read<SettingsProvider>();
    final habits = context.read<HabitProvider>();
    await settings.setRemindersEnabled(on);
    await habits.setRemindersEnabled(on);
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
    final settings = context.watch<SettingsProvider>();
    final auth = context.read<AuthService>();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const _Header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileCard(name: auth.profileName, email: auth.profileEmail),
                const _SectionTitle('Preferences'),
                _SettingsCard(
                  children: [
                    SwitchListTile(
                      secondary: const _TileIcon(
                        Icons.dark_mode_rounded,
                        AppTheme.primary,
                      ),
                      title: const Text('Dark mode'),
                      value: settings.darkMode,
                      onChanged: settings.setDarkMode,
                    ),
                    const _Line(),
                    SwitchListTile(
                      secondary: const _TileIcon(
                        Icons.notifications_rounded,
                        AppTheme.secondary,
                      ),
                      title: const Text('Daily reminders'),
                      subtitle: Text(
                        settings.remindersEnabled
                            ? 'On for habits with a reminder time'
                            : 'All reminders are off',
                      ),
                      value: settings.remindersEnabled,
                      onChanged: (on) => _setReminders(context, on),
                    ),
                    const _Line(),
                    ListTile(
                      leading: const _TileIcon(
                        Icons.calendar_today_rounded,
                        AppTheme.primary,
                      ),
                      title: const Text('Week starts on'),
                      subtitle: const Text('First day in the Calendar'),
                    ),
                    // Monday / Sunday buttons under the title.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: true, label: Text('Monday')),
                          ButtonSegment(value: false, label: Text('Sunday')),
                        ],
                        selected: {settings.weekStartsOnMonday},
                        onSelectionChanged: (picked) =>
                            settings.setWeekStartsOnMonday(picked.first),
                      ),
                    ),
                  ],
                ),
                const _SectionTitle('About'),
                const _SettingsCard(
                  children: [
                    ListTile(
                      leading: _TileIcon(
                        Icons.track_changes_rounded,
                        AppTheme.primary,
                      ),
                      title: Text('Habit Tracker'),
                      subtitle: Text('Version 1.0.0'),
                    ),
                    _Line(),
                    ListTile(
                      leading: _TileIcon(
                        Icons.school_rounded,
                        AppTheme.secondary,
                      ),
                      title: Text(
                        'Built during the SamCore Solution internship',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                    side: BorderSide(color: Colors.red.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Header ----------------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      margin: const EdgeInsets.only(bottom: 20),
      child: const SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Settings',
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.settings_rounded, color: Colors.white, size: 26),
                  ],
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Make the app yours',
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
    );
  }
}

// ---------------- Small pieces ----------------

/// Avatar with the first letter, the name and the email.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.name, required this.email});
  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : name[0].toUpperCase();
    return _SettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppTheme.secondary,
                child: Text(
                  letter,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textOf(context),
                      ),
                    ),
                    // Only show the email again if the name is not the email.
                    if (email.isNotEmpty && email != name)
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.mutedOf(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A rounded card holding a group of settings.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowOf(context),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: children),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppTheme.mutedOf(context),
        ),
      ),
    );
  }
}

/// Coloured square icon at the start of a setting.
class _TileIcon extends StatelessWidget {
  const _TileIcon(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color),
    );
  }
}

/// Thin divider between settings in one card.
class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 16,
      endIndent: 16,
      color: AppTheme.borderOf(context),
    );
  }
}
