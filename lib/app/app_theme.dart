import 'package:flutter/material.dart';

ThemeData buildLightTheme() {
  final base = ThemeData.light(useMaterial3: true);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: const Color(0xFF4B9EFF),
      secondary: const Color(0xFF9C6DFF),
      tertiary: const Color(0xFF50E3C2),
      surface: const Color(0xFFF9FBFF),
    ),
    appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    scaffoldBackgroundColor: const Color(0xFFF2F5FC),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      filled: true,
      fillColor: Colors.white,
    ),
  );
}

ThemeData buildDarkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: const Color(0xFF7DAFFF),
      secondary: const Color(0xFFD29BFF),
      tertiary: const Color(0xFF50E3C2),
      surface: const Color(0xFF1C1E26),
    ),
    scaffoldBackgroundColor: const Color(0xFF10121A),
    appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      filled: true,
      fillColor: const Color(0xFF1F212A),
    ),
  );
}
