import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../services/database_helper.dart';
import '../utils/app_theme.dart';
import '../utils/habit_icons.dart';
import '../utils/time_utils.dart';
import '../widgets/streak_badge.dart';

/// Adds a new habit, or edits one when [habit] is given.
class AddHabitScreen extends StatefulWidget {
  const AddHabitScreen({super.key, this.habit});

  /// The habit to edit. Null means "add a new habit".
  final Habit? habit;

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  TimeOfDay? _time;
  int? _selectedCategory; // index into habitCategories
  bool _saving = false; // stops a double tap from saving twice

  static const _categories = habitCategories;

  bool get _isEditing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    // Edit mode: fill the fields with the habit's saved data.
    final habit = widget.habit;
    if (habit != null) {
      _nameController.text = habit.name;
      final index = _categories.indexWhere((c) => c.label == habit.category);
      _selectedCategory = index == -1 ? null : index;
      _time = _parseTime(habit.reminderTime);
    }
  }

  /// Turns a saved time such as "8:30 AM" or "20:30" back into a TimeOfDay.
  static TimeOfDay? _parseTime(String text) {
    final t = parseReminderTime(text);
    return t == null ? null : TimeOfDay(hour: t.hour, minute: t.minute);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(FormFieldState<TimeOfDay> field) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked == null) return;
    setState(() => _time = picked);
    field.didChange(picked);
    // Clear the red "Please select a reminder time" message, if shown.
    if (field.hasError) field.validate();
  }

  void _selectCategory(int index) {
    setState(() {
      _selectedCategory = index;
      if (_nameController.text.trim().isEmpty) {
        _nameController.text = _categories[index].label;
      }
    });
  }

  Future<void> _saveHabit() async {
    // Checks the name and the reminder time; errors show in red under them.
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;

    // Grab these before the "await", while the screen is surely still open.
    final provider = context.read<HabitProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final old = widget.habit; // null when adding
    final habit = Habit(
      id: old?.id, // keeping the id makes this an update, not a new habit
      name: _nameController.text.trim(),
      category: _selectedCategory == null
          ? 'General'
          : _categories[_selectedCategory!].label,
      reminderTime: _time!.format(context),
      // Keep the original date when editing; today's date when adding.
      createdAt: old?.createdAt ?? DatabaseHelper.dateKey(DateTime.now()),
      // addHabit saves it under the logged-in user's uid.
      userId: old?.userId ?? provider.userId ?? '',
    );

    setState(() => _saving = true);
    try {
      // Both save to the database, then reload the Home list.
      if (_isEditing) {
        await provider.updateHabit(habit);
      } else {
        await provider.addHabit(habit);
      }
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Could not save habit: $e'),
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Habit updated successfully'
              : 'Habit saved successfully',
        ),
      ),
    );
    navigator.maybePop(); // back to Home
  }

  @override
  Widget build(BuildContext context) {
    // Header shrinks on short screens so the form has room to breathe.
    final screenHeight = MediaQuery.sizeOf(context).height;
    final headerHeight = (screenHeight * 0.32).clamp(200.0, 290.0);
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Teal header: collapses into a slim bar as you scroll.
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _CollapsingHeaderDelegate(
                    title: _isEditing ? 'Edit Habit' : 'Add Habit',
                    expandedHeight: headerHeight,
                    topPadding: topPadding,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: _SlideFadeIn(child: _buildFormCard()),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildSaveButton(),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textOf(context),
              ),
              decoration: const InputDecoration(
                labelText: 'Habit name',
                prefixIcon: Icon(Icons.edit_rounded, color: AppTheme.primary),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a habit name'
                  : null,
            ),
            const SizedBox(height: 28),
            const _SectionLabel('Choose a category'),
            Row(
              children: [
                for (var i = 0; i < _categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _CategoryTile(
                      category: _categories[i],
                      selected: _selectedCategory == i,
                      onTap: () => _selectCategory(i),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 28),
            const _SectionLabel('Daily reminder'),
            // FormField lets the reminder time be validated with the form.
            FormField<TimeOfDay>(
              validator: (_) =>
                  _time == null ? 'Please select a reminder time' : null,
              builder: _buildReminderTile,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderTile(FormFieldState<TimeOfDay> field) {
    final picked = _time != null;
    final errorColor = Theme.of(context).colorScheme.error;
    final tile = Material(
      color: Theme.of(context).inputDecorationTheme.fillColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _pickTime(field),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: field.hasError
                  ? errorColor
                  : (picked
                        ? AppTheme.primary
                        : AppTheme.inputBorderOf(context)),
              width: picked || field.hasError ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppTheme.secondary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  picked ? _time!.format(context) : 'Pick reminder time',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: picked ? FontWeight.bold : FontWeight.w500,
                    color: AppTheme.textOf(context),
                  ),
                ),
              ),
              const Icon(
                Icons.access_time_rounded,
                color: AppTheme.primary,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );

    // Red error message under the tile, like the name field has.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile,
        if (field.hasError)
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8),
            child: Text(
              field.errorText!,
              style: TextStyle(color: errorColor, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              width: double.infinity,
              height: 58,
              decoration: BoxDecoration(
                gradient: AppTheme.buttonGradient,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.secondary.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _saving ? null : _saveHabit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: Text(_isEditing ? 'Update' : 'Save Habit'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Collapsing header ----------------

class _CollapsingHeaderDelegate extends SliverPersistentHeaderDelegate {
  _CollapsingHeaderDelegate({
    required this.title,
    required this.expandedHeight,
    required this.topPadding,
  });

  final String title;
  final double expandedHeight;
  final double topPadding;
  static const double _toolbarHeight = 64;
  static const double _maxCurve = 50;

  @override
  double get minExtent => topPadding + _toolbarHeight;

  @override
  double get maxExtent => math.max(topPadding + expandedHeight, minExtent);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = maxExtent - minExtent;
    // 0 = fully expanded, 1 = fully collapsed
    final t = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final currentHeight = math.max(maxExtent - shrinkOffset, minExtent);
    final curve = _maxCurve * (1 - t);
    final illustrationHeight =
        currentHeight - topPadding - _toolbarHeight - curve;

    return ClipPath(
      clipper: _CurvedBottomClipper(curve),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft clouds drift and fade as the header collapses
            Positioned(
              left: -20,
              bottom: 30 + 40 * t,
              child: Opacity(opacity: 1 - t, child: const _Cloud(150)),
            ),
            Positioned(
              right: -30,
              bottom: 50 + 40 * t,
              child: Opacity(opacity: 1 - t, child: const _Cloud(170)),
            ),

            // Illustration shrinks and fades out
            if (illustrationHeight > 12)
              Positioned(
                top: topPadding + _toolbarHeight,
                left: 0,
                right: 0,
                height: illustrationHeight,
                child: Opacity(
                  opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 1 - 0.3 * t,
                    child: const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: FittedBox(child: _Illustration()),
                    ),
                  ),
                ),
              ),

            // Toolbar: always visible, title shrinks a little
            Positioned(
              top: topPadding,
              left: 0,
              right: 0,
              height: _toolbarHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 4),
                    // Title and badge share the bar; on narrow phones
                    // both shrink to fit instead of being cut off.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: lerpDouble(26, 21, t),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Selector listens in its own build; calling
                    // context.select here (during sliver layout) throws.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Selector<HabitProvider, int>(
                          selector: (_, p) => p.streak,
                          builder: (_, days, _) => StreakBadge(days: days),
                        ),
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

  @override
  bool shouldRebuild(covariant _CollapsingHeaderDelegate oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.expandedHeight != expandedHeight ||
      oldDelegate.topPadding != topPadding;
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  _CurvedBottomClipper(this.depth);
  final double depth;

  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - depth)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + depth * 0.4,
        size.width,
        size.height - depth,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _CurvedBottomClipper oldClipper) =>
      oldClipper.depth != depth;
}

/// Gently floats the clipboard illustration up and down forever.
class _Illustration extends StatefulWidget {
  const _Illustration();

  @override
  State<_Illustration> createState() => _IllustrationState();
}

class _IllustrationState extends State<_Illustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -6 + 12 * v),
          child: child,
        );
      },
      child: const _IllustrationArt(),
    );
  }
}

class _IllustrationArt extends StatelessWidget {
  const _IllustrationArt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 200,
        height: 150,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Clipboard
            Positioned(
              left: 40,
              top: 10,
              child: Transform.rotate(
                angle: -0.12,
                child: Container(
                  width: 100,
                  height: 125,
                  padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Column(
                    children: [
                      _CheckLine(),
                      SizedBox(height: 10),
                      _CheckLine(),
                      SizedBox(height: 10),
                      _CheckLine(checked: false),
                    ],
                  ),
                ),
              ),
            ),
            // Clip on top of the clipboard
            Positioned(
              left: 72,
              top: 2,
              child: Transform.rotate(
                angle: -0.12,
                child: Container(
                  width: 36,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppTheme.gold,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            // Plant pot
            Positioned(
              right: 8,
              bottom: 0,
              child: Column(
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    color: Color(0xFF7BD389),
                    size: 44,
                  ),
                  Container(
                    width: 40,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: AppTheme.secondary,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(4),
                        bottom: Radius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Sparkle
            const Positioned(
              left: 14,
              top: 0,
              child: Icon(Icons.auto_awesome, color: AppTheme.gold, size: 24),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine({this.checked = true});
  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: checked ? AppTheme.primary : const Color(0xFFE3EEEC),
            borderRadius: BorderRadius.circular(5),
          ),
          child: checked
              ? const Icon(Icons.check, color: Colors.white, size: 14)
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              color: const Color(0xFFE3EEEC),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ],
    );
  }
}

class _Cloud extends StatelessWidget {
  const _Cloud(this.size);
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 0.6,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size),
      ),
    );
  }
}

// ---------------- Category picker ----------------

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final HabitCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: category.label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 52,
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.primary
                  : category.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? AppTheme.primary.withValues(alpha: 0.35)
                    : Colors.transparent,
                width: 3,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            ),
            child: Icon(
              category.icon,
              color: selected ? Colors.white : category.color,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides its child up and fades it in once, when the screen opens.
class _SlideFadeIn extends StatelessWidget {
  const _SlideFadeIn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 40 * (1 - v)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppTheme.textOf(context),
        ),
      ),
    );
  }
}
