import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Highlighted "🔥 N day streak" badge. Glows and gently pulses while the
/// streak is active.
class StreakBadge extends StatefulWidget {
  const StreakBadge({super.key, required this.days});
  final int days;

  @override
  State<StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(StreakBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    if (widget.days > 0) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.days > 0;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_pulse.value);
        return Transform.scale(
          scale: 1 + 0.05 * v,
          child: Container(
            padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
            decoration: BoxDecoration(
              gradient: active ? AppTheme.streakGradient : null,
              color: active ? null : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 2,
              ),
              boxShadow: [
                if (active)
                  BoxShadow(
                    color: AppTheme.secondary.withValues(
                      alpha: 0.35 + 0.25 * v,
                    ),
                    blurRadius: 12 + 8 * v,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: active
                  ? Colors.white.withValues(alpha: 0.25)
                  : AppTheme.secondary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: active ? Colors.white : AppTheme.secondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${widget.days} day streak',
            style: TextStyle(
              color: active ? Colors.white : AppTheme.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
