import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _ringBlue = Color(0xFF183A66);

  /// Primary sesuai desain canvas: merah #D00000 (light) / #FF4B4B (dark).
  static const _primaryLight = Color(0xFFD00000);
  static const _primaryDark = Color(0xFFFF4B4B);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(seedColor: _ringBlue, brightness: brightness).copyWith(
      primary: isLight ? _primaryLight : _primaryDark,
      onPrimary: isLight ? Colors.white : const Color(0xFF2B0505),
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
