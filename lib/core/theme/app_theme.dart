import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _ringBlue = Color(0xFF183A66);

  /// Primary sesuai desain canvas: merah #D00000 (light) / #FF4B4B (dark).
  static const _primaryLight = Color(0xFFD00000);
  static const _primaryDark = Color(0xFFFF4B4B);

  /// Background dasar sesuai canvas.
  static const _bgLight = Color(0xFFEEF1F5);
  static const _bgDark = Color(0xFF0E0F11);

  /// Gradasi background tipis & soft: glow hangat dari pojok kiri atas,
  /// memudar ke warna dasar (mengikuti desain canvas).
  static Gradient backgroundGradient(Brightness brightness) => brightness == Brightness.light
      ? const RadialGradient(
          center: Alignment(-0.7, -1.1),
          radius: 1.5,
          colors: [Color(0xFFFAE7E5), _bgLight],
          stops: [0, 0.7],
        )
      : const RadialGradient(
          center: Alignment(-0.7, -1.1),
          radius: 1.5,
          colors: [Color(0xFF31171A), _bgDark],
          stops: [0, 0.7],
        );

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
      // Transparan: gradasi global dipasang di root app (app.dart).
      scaffoldBackgroundColor: Colors.transparent,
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
