import 'package:flutter/material.dart';

/// Tema aplikasi mengikuti desain canvas (boxingdrill.pen):
/// netral soft + primary merah #D00000 (light) / #FF4B4B (dark).
abstract final class AppTheme {
  // Token warna desain.
  static const _primaryLight = Color(0xFFD00000);
  static const _primaryDark = Color(0xFFFF4B4B);
  static const _onPrimaryDark = Color(0xFF2B0505);
  static const _bgLight = Color(0xFFEEF1F5);
  static const _bgDark = Color(0xFF0E0F11);
  static const _surfaceLight = Color(0xFFFFFFFF);
  static const _surfaceDark = Color(0xFF1B1E22);
  static const _inkLight = Color(0xFF16202B);
  static const _inkDark = Color(0xFFF3F4F6);
  static const _inkDimLight = Color(0xFF64748B);
  static const _inkDimDark = Color(0xFF9BA1A8);
  static const _outlineLight = Color(0xFFD3DAE3);
  static const _outlineDark = Color(0xFF2A2E33);
  static const _ringBlue = Color(0xFF183A66);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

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

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final base = ColorScheme.fromSeed(seedColor: _ringBlue, brightness: brightness);
    final scheme = base.copyWith(
      // Primary sesuai desain.
      primary: isLight ? _primaryLight : _primaryDark,
      onPrimary: isLight ? Colors.white : _onPrimaryDark,
      // Permukaan netral sesuai desain: kartu putih (light) / abu gelap (dark).
      surface: isLight ? _surfaceLight : _surfaceDark,
      onSurface: isLight ? _inkLight : _inkDark,
      onSurfaceVariant: isLight ? _inkDimLight : _inkDimDark,
      outline: isLight ? _outlineLight : _outlineDark,
      outlineVariant: isLight ? _outlineLight : _outlineDark,
      // Kontainer: kartu = surface, elemen di dalam kartu = warna bg desain.
      surfaceContainerLowest: isLight ? _surfaceLight : const Color(0xFF16181B),
      surfaceContainerLow: isLight ? _surfaceLight : _surfaceDark,
      surfaceContainer: isLight ? _surfaceLight : _surfaceDark,
      surfaceContainerHigh: isLight ? _bgLight : _bgDark,
      surfaceContainerHighest: isLight ? _bgLight : _bgDark,
      surfaceTint: Colors.transparent,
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
