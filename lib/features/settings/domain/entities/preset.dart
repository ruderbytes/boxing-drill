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
    final isEn = lang == VoiceLanguage.english;
    return switch (id) {
      'builtin-amateur' => isEn ? 'Amateur Fundamentals' : 'Dasar Amatir (3 Ronde)',
      'builtin-pro-sparring' => isEn ? 'Pro Sparring Standard' : 'Sparring Pro (6 Ronde)',
      'builtin-heavy-bag' => isEn ? 'Heavy Bag Burnout' : 'Daya Tahan Sandsack (5 Ronde)',
      'builtin-speed-reflex' => isEn ? 'Speed & Reflex Drill' : 'Refleks & Kecepatan (4 Ronde)',
      'builtin-defense-counter' => isEn ? 'Defense & Counter Drill' : 'Pertahanan & Counter (6 Ronde)',
      'builtin-championship' => isEn ? 'Championship Distance' : 'Sabuk Juara (12 Ronde)',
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
