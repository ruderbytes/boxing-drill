import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter/foundation.dart';

/// Tingkat kesulitan combo buatan pengguna.
enum Difficulty { beginner, intermediate, advanced }

extension DifficultyLabel on Difficulty {
  String labelFor(VoiceLanguage lang) {
    return switch (this) {
      Difficulty.beginner => tr(
          lang,
          en: 'Beginner',
          id: 'Pemula',
          es: 'Principiante',
          ja: '初心者',
          fr: 'Débutant',
        ),
      Difficulty.intermediate => tr(
          lang,
          en: 'Intermediate',
          id: 'Menengah',
          es: 'Intermedio',
          ja: '中級者',
          fr: 'Intermédiaire',
        ),
      Difficulty.advanced => tr(
          lang,
          en: 'Advanced',
          id: 'Lanjut',
          es: 'Avanzado',
          ja: '上級者',
          fr: 'Avancé',
        ),
    };
  }

  String get label => labelFor(VoiceLanguage.english);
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
