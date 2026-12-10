import 'package:flutter/material.dart';

abstract final class AppTheme {
  // Centraliza as cores e os contornos dos campos no Material 3.
  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF006A60),
      surface: const Color(0xFFF7F9F7),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
