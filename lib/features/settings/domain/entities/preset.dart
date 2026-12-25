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
      id: 'builtin-cardio',
      name: '5-Round Cardio',
      rounds: 5,
      roundSeconds: 120,
      restSeconds: 30,
      prepSeconds: 5,
      comboPauseSeconds: 1.5,
      punchGapSeconds: 0.5,
      shuffle: true,
      builtIn: true,
    ),
    Preset(
      id: 'builtin-technique',
      name: 'Beginner Technique',
      rounds: 3,
      roundSeconds: 180,
      restSeconds: 60,
      prepSeconds: 5,
      comboPauseSeconds: 3,
      punchGapSeconds: 0.9,
      shuffle: true,
      builtIn: true,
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

  String nameFor(VoiceLanguage lang) {
    if (!builtIn) return name;
    final isEn = lang == VoiceLanguage.english;
    if (id == 'builtin-cardio') return isEn ? '5-Round Cardio' : 'Kardio 5 ronde';
    if (id == 'builtin-technique') return isEn ? 'Beginner Technique' : 'Teknik pemula';
    return name;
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
      );
}
