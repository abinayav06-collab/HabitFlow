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

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: secondary,
    ),
    scaffoldBackgroundColor: background,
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
      fillColor: const Color(0xFFF5FBFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFCFE5E1)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: textDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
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
          color: states.contains(WidgetState.selected) ? secondary : textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? secondary : textMuted,
        ),
      ),
    ),
  );
}
