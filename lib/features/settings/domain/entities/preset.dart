import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter/foundation.dart';

/// Paket pengaturan waktu yang bisa dipakai ulang.
@immutable
class Preset {
  const Preset({
    required this.id,
    required this.name,
    required this.rounds,
    required this.roundSeconds,
    required this.restSeconds,
    this.prepSeconds = 5,
    required this.comboPauseSeconds,
    required this.punchGapSeconds,
    this.shuffle = true,
    this.builtIn = false,
    this.isPro = false,
  });

  factory Preset.fromSettings({
    required String id,
    required String name,
    required DrillSettings settings,
  }) =>
      Preset(
        id: id,
        name: name,
        rounds: settings.rounds,
        roundSeconds: settings.roundSeconds,
        restSeconds: settings.restSeconds,
        prepSeconds: settings.prepSeconds,
        comboPauseSeconds: settings.comboPauseSeconds,
        punchGapSeconds: settings.punchGapSeconds,
        shuffle: settings.shuffle,
      );

  static const builtIns = [
    Preset(
      id: 'builtin-amateur',
      name: 'Amateur Fundamentals',
      rounds: 3,
      roundSeconds: 180,
      restSeconds: 60,
      prepSeconds: 5,
      comboPauseSeconds: 2.0,
      punchGapSeconds: 0.6,
      shuffle: true,
      builtIn: true,
      isPro: false,
    ),
    Preset(
      id: 'builtin-pro-sparring',
      name: 'Pro Sparring Standard',
      rounds: 6,
      roundSeconds: 180,
      restSeconds: 60,
      prepSeconds: 5,
      comboPauseSeconds: 1.8,
      punchGapSeconds: 0.5,
      shuffle: true,
      builtIn: true,
      isPro: true,
    ),
    Preset(
      id: 'builtin-heavy-bag',
      name: 'Heavy Bag Burnout',
      rounds: 5,
      roundSeconds: 120,
      restSeconds: 30,
      prepSeconds: 5,
      comboPauseSeconds: 1.2,
      punchGapSeconds: 0.5,
      shuffle: true,
      builtIn: true,
      isPro: true,
    ),
    Preset(
      id: 'builtin-speed-reflex',
      name: 'Speed & Reflex Drill',
      rounds: 4,
      roundSeconds: 120,
      restSeconds: 30,
      prepSeconds: 5,
      comboPauseSeconds: 1.0,
      punchGapSeconds: 0.4,
      shuffle: true,
      builtIn: true,
      isPro: true,
    ),
    Preset(
      id: 'builtin-defense-counter',
      name: 'Defense & Counter Drill',
      rounds: 6,
      roundSeconds: 180,
      restSeconds: 45,
      prepSeconds: 5,
      comboPauseSeconds: 1.5,
      punchGapSeconds: 0.5,
      shuffle: true,
      builtIn: true,
      isPro: true,
    ),
    Preset(
      id: 'builtin-championship',
      name: 'Championship Distance',
      rounds: 12,
      roundSeconds: 180,
      restSeconds: 60,
      prepSeconds: 5,
      comboPauseSeconds: 2.0,
      punchGapSeconds: 0.6,
      shuffle: true,
      builtIn: true,
      isPro: true,
    ),
  ];

  final String id;
  final String name;
  final int rounds;
  final int roundSeconds;
  final int restSeconds;
  final int prepSeconds;
  final double comboPauseSeconds;
  final double punchGapSeconds;
  final bool shuffle;
  final bool builtIn;
  final bool isPro;

  String nameFor(VoiceLanguage lang) {
    if (!builtIn) return name;
    return switch (id) {
      'builtin-amateur' => switch (lang) {
          VoiceLanguage.english => 'Amateur Fundamentals',
          VoiceLanguage.indonesian => 'Dasar Amatir (3 Ronde)',
          VoiceLanguage.spanish => 'Fundamentos Amateur (3 Rondas)',
          VoiceLanguage.japanese => 'アマチュア基礎 (3ラウンド)',
          VoiceLanguage.french => 'Fondamentaux Amateur (3 Rounds)',
        },
      'builtin-pro-sparring' => switch (lang) {
          VoiceLanguage.english => 'Pro Sparring Standard',
          VoiceLanguage.indonesian => 'Sparring Pro (6 Ronde)',
          VoiceLanguage.spanish => 'Sparring Profesional (6 Rondas)',
          VoiceLanguage.japanese => 'プロスパーリング (6ラウンド)',
          VoiceLanguage.french => 'Sparring Pro Standard (6 Rounds)',
        },
      'builtin-heavy-bag' => switch (lang) {
          VoiceLanguage.english => 'Heavy Bag Burnout',
          VoiceLanguage.indonesian => 'Daya Tahan Sandsack (5 Ronde)',
          VoiceLanguage.spanish => 'Resistencia en Saco (5 Rondas)',
          VoiceLanguage.japanese => 'サンドバッグ耐久 (5ラウンド)',
          VoiceLanguage.french => 'Endurance Sac Lourd (5 Rounds)',
        },
      'builtin-speed-reflex' => switch (lang) {
          VoiceLanguage.english => 'Speed & Reflex Drill',
          VoiceLanguage.indonesian => 'Refleks & Kecepatan (4 Ronde)',
          VoiceLanguage.spanish => 'Velocidad y Reflejos (4 Rondas)',
          VoiceLanguage.japanese => 'スピード＆リフレックス (4ラウンド)',
          VoiceLanguage.french => 'Vitesse et Réflexes (4 Rounds)',
        },
      'builtin-defense-counter' => switch (lang) {
          VoiceLanguage.english => 'Defense & Counter Drill',
          VoiceLanguage.indonesian => 'Pertahanan & Counter (6 Ronde)',
          VoiceLanguage.spanish => 'Defensa y Contraataque (6 Rondas)',
          VoiceLanguage.japanese => 'ディフェンス＆カウンター (6ラウンド)',
          VoiceLanguage.french => 'Défense et Riposte (6 Rounds)',
        },
      'builtin-championship' => switch (lang) {
          VoiceLanguage.english => 'Championship Distance',
          VoiceLanguage.indonesian => 'Sabuk Juara (12 Ronde)',
          VoiceLanguage.spanish => 'Distancia de Campeonato (12 Rondas)',
          VoiceLanguage.japanese => 'チャンピオンシップ (12ラウンド)',
          VoiceLanguage.french => 'Distance Championnat (12 Rounds)',
        },
      _ => name,
    };
  }

  DrillSettings applyTo(DrillSettings base) => base.copyWith(
        rounds: rounds,
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        prepSeconds: prepSeconds,
        comboPauseSeconds: comboPauseSeconds,
        punchGapSeconds: punchGapSeconds,
        shuffle: shuffle,
      );

  Preset copyWith({
    String? id,
    String? name,
    int? rounds,
    int? roundSeconds,
    int? restSeconds,
    int? prepSeconds,
    double? comboPauseSeconds,
    double? punchGapSeconds,
    bool? shuffle,
    bool? builtIn,
    bool? isPro,
  }) =>
      Preset(
        id: id ?? this.id,
        name: name ?? this.name,
        rounds: rounds ?? this.rounds,
        roundSeconds: roundSeconds ?? this.roundSeconds,
        restSeconds: restSeconds ?? this.restSeconds,
        prepSeconds: prepSeconds ?? this.prepSeconds,
        comboPauseSeconds: comboPauseSeconds ?? this.comboPauseSeconds,
        punchGapSeconds: punchGapSeconds ?? this.punchGapSeconds,
        shuffle: shuffle ?? this.shuffle,
        builtIn: builtIn ?? this.builtIn,
        isPro: isPro ?? this.isPro,
      );
}
