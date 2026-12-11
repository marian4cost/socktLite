// Uso o Material 3 como base e defino as cores e as bordas dos campos num só
// lugar. As telas usam esse mesmo padrão visual.

// No roteiro — Compare o campo Buscar no catálogo com o campo Nome do
// estoque. As duas telas recebem o mesmo padrão de cores e bordas.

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
