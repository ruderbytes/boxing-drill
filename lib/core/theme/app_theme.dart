import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _ringBlue = Color(0xFF183A66);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(seedColor: _ringBlue, brightness: brightness).copyWith(
      primary: isLight ? const Color(0xFFD62828) : const Color(0xFFFF6B6B),
      onPrimary: isLight ? Colors.white : const Color(0xFF0F2347),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
