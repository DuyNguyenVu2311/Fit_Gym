import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const background = Color(0xFF141415);
  static const card = Color(0xFF19191B);
  static const raised = Color(0xFF232325);
  static const accent = Color(0xFFFF6A2B);
  static const ink = Color(0xFFEDEDED);
  static const muted = Color(0xFFA1A1A6);
  static const faint = Color(0xFF85858B);
  static const line = Color(0x14EDEDED);
  static const positive = Color(0xFF4CC38A);
  static const negative = Color(0xFFE5484D);
  static const rail = Color(0xFF0F0F10);

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: background,
      surface: background,
      onSurface: ink,
      error: negative,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      visualDensity: VisualDensity.standard,
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: line,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: ink,
          fontSize: 34,
          height: 1.18,
          fontWeight: FontWeight.w600,
        ),
        headlineMedium: TextStyle(
          color: ink,
          fontSize: 28,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        headlineSmall: TextStyle(
          color: ink,
          fontSize: 22,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: ink,
          fontSize: 17,
          height: 1.3,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: ink,
          fontSize: 15,
          height: 1.3,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: ink, fontSize: 15, height: 1.35),
        bodyMedium: TextStyle(color: ink, fontSize: 14, height: 1.35),
        bodySmall: TextStyle(color: muted, fontSize: 13, height: 1.4),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: rail,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 49,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            color: states.contains(WidgetState.selected) ? ink : faint,
            fontWeight: FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? accent : faint,
            size: 23,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: background,
          disabledBackgroundColor: raised,
          disabledForegroundColor: faint,
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        labelStyle: const TextStyle(color: muted),
        hintStyle: const TextStyle(color: faint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent),
        ),
      ),
    );
  }
}
