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
    required this.comboPauseSeconds,
    required this.punchGapSeconds,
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
        comboPauseSeconds: settings.comboPauseSeconds,
        punchGapSeconds: settings.punchGapSeconds,
      );

  static const builtIns = [
    Preset(
      id: 'builtin-cardio',
      name: 'Kardio 5 ronde',
      rounds: 5,
      roundSeconds: 120,
      restSeconds: 30,
      comboPauseSeconds: 1.5,
      punchGapSeconds: 0.5,
      builtIn: true,
    ),
    Preset(
      id: 'builtin-technique',
      name: 'Teknik pemula',
      rounds: 3,
      roundSeconds: 180,
      restSeconds: 60,
      comboPauseSeconds: 3,
      punchGapSeconds: 0.9,
      builtIn: true,
    ),
  ];

  final String id;
  final String name;
  final int rounds;
  final int roundSeconds;
  final int restSeconds;
  final double comboPauseSeconds;
  final double punchGapSeconds;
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
        comboPauseSeconds: comboPauseSeconds,
        punchGapSeconds: punchGapSeconds,
      );
}
