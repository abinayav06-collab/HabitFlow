import 'package:flutter/material.dart';

class AppTheme {
  // Ocean teal + sunset orange palette
  static const Color primary = Color(0xFF00A896); // teal
  static const Color primaryDark = Color(0xFF05668D); // deep ocean blue
  static const Color secondary = Color(0xFFFF8C42); // sunset orange
  static const Color secondaryLight = Color(0xFFFFB37A);
  static const Color gold = Color(0xFFFFC145);
  static const Color background = Color(0xFFEAF7F5); // light mint
  static const Color textDark = Color(0xFF1F3B4D);
  static const Color textMuted = Color(0xFF6B8290);
  static const Color card = Colors.white;
  static const Color cardBorder = Color(0xFFDCEDEA);
  static const Color success = Color(0xFF2EBD85); // completed green
  static const Color successLight = Color(0xFFE2F7EE); // completed card
  static const Color shadow = Color(0x1405668D); // soft blue shadow

  // Calendar day status
  static const Color dayComplete = success; // all habits done
  static const Color dayPartial = gold; // some habits done
  static const Color dayMissed = Color(0xFFB9C6CE); // none done
  static const Color dayDisabled = Color(0xFFC3D3D8); // future / outside
  static const Color chevronBg = Color(0xFFEEF5F4);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary],
  );

  static const LinearGradient streakGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, secondary],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [secondary, secondaryLight],
  );

  // ---------------- Dark mode colours ----------------
  // Same teal and orange; only the backgrounds, cards and text change.
  static const Color darkBackground = Color(0xFF0F1B1F);
  static const Color darkCard = Color(0xFF1A2A2F);
  static const Color darkCardBorder = Color(0xFF2A3D43);
  static const Color darkText = Color(0xFFE6F1F0);
  static const Color darkTextMuted = Color(0xFF9BB0B8);
  static const Color darkSuccessLight = Color(0xFF16382D); // completed card
  static const Color darkSoft = Color(0xFF22343A); // chips, input fill
  static const Color darkDayMissed = Color(0xFF5C6F77);
  static const Color darkDayDisabled = Color(0xFF3E5157);

  // ---------------- Colours that follow the theme ----------------
  // Screens call these instead of the fixed colours above, so the same
  // widget looks right in light and dark mode.

  /// True when the dark theme is on.
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color backgroundOf(BuildContext c) =>
      isDark(c) ? darkBackground : background;
  static Color cardOf(BuildContext c) => isDark(c) ? darkCard : card;
  static Color borderOf(BuildContext c) =>
      isDark(c) ? darkCardBorder : cardBorder;
  static Color textOf(BuildContext c) => isDark(c) ? darkText : textDark;
  static Color mutedOf(BuildContext c) => isDark(c) ? darkTextMuted : textMuted;
  static Color doneCardOf(BuildContext c) =>
      isDark(c) ? darkSuccessLight : successLight;
  static Color softOf(BuildContext c) => isDark(c) ? darkSoft : chevronBg;
  static Color dayMissedOf(BuildContext c) =>
      isDark(c) ? darkDayMissed : dayMissed;
  static Color dayDisabledOf(BuildContext c) =>
      isDark(c) ? darkDayDisabled : dayDisabled;
  static Color inputBorderOf(BuildContext c) =>
      isDark(c) ? darkCardBorder : const Color(0xFFCFE5E1);
  static Color shadowOf(BuildContext c) =>
      isDark(c) ? const Color(0x33000000) : shadow;

  // ---------------- Themes ----------------

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// One recipe for both themes; dark mode only swaps the surface colours.
  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? darkCard : card;
    final muted = isDark ? darkTextMuted : textMuted;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        primary: primary,
        secondary: secondary,
        surface: isDark ? darkCard : null,
        onSurface: isDark ? darkText : null,
      ),
      scaffoldBackgroundColor: isDark ? darkBackground : background,
      dialogTheme: DialogThemeData(backgroundColor: isDark ? darkCard : null),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSoft : const Color(0xFFF5FBFA),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? darkCardBorder : const Color(0xFFCFE5E1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? darkSoft : textDark,
        contentTextStyle: isDark ? const TextStyle(color: darkText) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? primary : null,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: secondary.withValues(alpha: 0.16),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 26,
            color: states.contains(WidgetState.selected) ? secondary : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 13,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? secondary : muted,
          ),
        ),
      ),
    );
  }
}
