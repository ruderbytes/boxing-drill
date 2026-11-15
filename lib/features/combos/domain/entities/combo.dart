import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter/foundation.dart';

/// Tingkat kesulitan combo buatan pengguna.
enum Difficulty { beginner, intermediate, advanced }

extension DifficultyLabel on Difficulty {
  String labelFor(VoiceLanguage lang) {
    final isEn = lang == VoiceLanguage.english;
    return switch (this) {
      Difficulty.beginner => isEn ? 'Beginner' : 'Pemula',
      Difficulty.intermediate => isEn ? 'Intermediate' : 'Menengah',
      Difficulty.advanced => isEn ? 'Advanced' : 'Lanjut',
    };
  }

  String get label => labelFor(VoiceLanguage.indonesian);
}

@immutable
class Combo {
  const Combo({
    required this.id,
    required this.punches,
    this.enabled = true,
    this.name,
    this.description,
    this.difficulty,
  });

  final String id;
  final List<Punch> punches;
  final bool enabled;

  /// Nama buatan pengguna; null untuk combo lama/seed.
  final String? name;

  /// Deskripsi opsional.
  final String? description;

  /// Tingkat kesulitan opsional.
  final Difficulty? difficulty;

  /// Contoh: "1-1-2".
  String get label => punches.map((p) => p.code).join('-');

  /// Nama yang tampil di layar: nama buatan, atau kodenya.
  String get displayName => (name == null || name!.trim().isEmpty) ? label : name!;

  Combo copyWith({
    bool? enabled,
    String? name,
    String? description,
    Difficulty? difficulty,
  }) =>
      Combo(
        id: id,
        punches: punches,
        enabled: enabled ?? this.enabled,
        name: name ?? this.name,
        description: description ?? this.description,
        difficulty: difficulty ?? this.difficulty,
      );
}
