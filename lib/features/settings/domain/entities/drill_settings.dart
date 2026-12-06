import 'package:flutter/foundation.dart';

enum Stance { orthodox, southpaw }

enum VoiceLanguage {
  english('en', 'en-US'),
  indonesian('id', 'id-ID');

  const VoiceLanguage(this.code, this.ttsLocale);

  /// Nama folder aset: assets/audio/voices/<code>/
  final String code;
  final String ttsLocale;
}

@immutable
class DrillSettings {
  const DrillSettings({
    this.rounds = 3,
    this.roundSeconds = 180,
    this.restSeconds = 60,
    this.prepSeconds = 5,
    this.comboPauseSeconds = 2.0,
    this.punchGapSeconds = 0.6,
    this.speechRate = 1.1,
    this.stance = Stance.orthodox,
    this.shuffle = true,
    this.voiceLanguage = VoiceLanguage.english,
    this.vibration = true,
    this.timerRounds = 5,
    this.timerRoundSeconds = 120,
    this.timerRestSeconds = 30,
    this.timerPrepSeconds = 5,
    this.reminderEnabled = true,
    this.reminderHour = 18,
    this.reminderMinute = 0,
  });

  // Pengaturan mode Combo
  final int rounds;
  final int roundSeconds;
  final int restSeconds;
  final int prepSeconds;

  final double comboPauseSeconds;
  final double punchGapSeconds;
  final double speechRate;
  final Stance stance;
  final bool shuffle;
  final VoiceLanguage voiceLanguage;
  final bool vibration;

  // Pengaturan terpisah untuk mode Timer murni
  final int timerRounds;
  final int timerRoundSeconds;
  final int timerRestSeconds;
  final int timerPrepSeconds;

  // Pengaturan Pengingat Latihan Harian
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  Duration get comboPause => _seconds(comboPauseSeconds);
  Duration get punchGap => _seconds(punchGapSeconds);

  static Duration _seconds(double value) =>
      Duration(milliseconds: (value * 1000).round());

  /// Mengembalikan [DrillSettings] yang sudah disesuaikan dengan mode aktif (Combo atau Timer).
  DrillSettings forMode(bool isTimerMode) => isTimerMode
      ? copyWith(
          rounds: timerRounds,
          roundSeconds: timerRoundSeconds,
          restSeconds: timerRestSeconds,
          prepSeconds: timerPrepSeconds,
        )
      : this;

  DrillSettings copyWith({
    int? rounds,
    int? roundSeconds,
    int? restSeconds,
    int? prepSeconds,
    double? comboPauseSeconds,
    double? punchGapSeconds,
    double? speechRate,
    Stance? stance,
    bool? shuffle,
    VoiceLanguage? voiceLanguage,
    bool? vibration,
    int? timerRounds,
    int? timerRoundSeconds,
    int? timerRestSeconds,
    int? timerPrepSeconds,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) =>
      DrillSettings(
        rounds: rounds ?? this.rounds,
        roundSeconds: roundSeconds ?? this.roundSeconds,
        restSeconds: restSeconds ?? this.restSeconds,
        prepSeconds: prepSeconds ?? this.prepSeconds,
        comboPauseSeconds: comboPauseSeconds ?? this.comboPauseSeconds,
        punchGapSeconds: punchGapSeconds ?? this.punchGapSeconds,
        speechRate: speechRate ?? this.speechRate,
        stance: stance ?? this.stance,
        shuffle: shuffle ?? this.shuffle,
        voiceLanguage: voiceLanguage ?? this.voiceLanguage,
        vibration: vibration ?? this.vibration,
        timerRounds: timerRounds ?? this.timerRounds,
        timerRoundSeconds: timerRoundSeconds ?? this.timerRoundSeconds,
        timerRestSeconds: timerRestSeconds ?? this.timerRestSeconds,
        timerPrepSeconds: timerPrepSeconds ?? this.timerPrepSeconds,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
      );
}
