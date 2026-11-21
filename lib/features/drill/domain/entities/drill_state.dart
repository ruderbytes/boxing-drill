import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter/foundation.dart';

enum DrillPhase { idle, prep, work, rest, finished }

/// Masukan untuk satu sesi drill.
@immutable
class DrillConfig {
  const DrillConfig({
    required this.settings,
    required this.combos,
    this.isTimerMode = false,
  });

  final DrillSettings settings;

  /// Hanya combo aktif; boleh kosong bila isTimerMode true.
  final List<Combo> combos;
  final bool isTimerMode;
}

@immutable
class DrillState {
  const DrillState({
    this.phase = DrillPhase.idle,
    this.paused = false,
    this.round = 0,
    this.totalRounds = 0,
    this.remaining = Duration.zero,
    this.combo,
    this.activeIndex = -1,
    this.isTimerMode = false,
  });

  final DrillPhase phase;
  final bool paused;
  final int round;
  final int totalRounds;
  final Duration remaining;
  final Combo? combo;

  /// Indeks pukulan yang sedang disebut, -1 bila tidak ada.
  final int activeIndex;
  final bool isTimerMode;

  bool get isActive =>
      phase == DrillPhase.prep ||
      phase == DrillPhase.work ||
      phase == DrillPhase.rest;

  DrillState copyWith({
    DrillPhase? phase,
    bool? paused,
    int? round,
    int? totalRounds,
    Duration? remaining,
    Combo? combo,
    bool clearCombo = false,
    int? activeIndex,
    bool? isTimerMode,
  }) =>
      DrillState(
        phase: phase ?? this.phase,
        paused: paused ?? this.paused,
        round: round ?? this.round,
        totalRounds: totalRounds ?? this.totalRounds,
        remaining: remaining ?? this.remaining,
        combo: clearCombo ? null : combo ?? this.combo,
        activeIndex: activeIndex ?? this.activeIndex,
        isTimerMode: isTimerMode ?? this.isTimerMode,
      );
}
