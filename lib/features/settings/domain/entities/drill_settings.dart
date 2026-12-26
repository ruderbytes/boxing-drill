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
class ReminderDayConfig {
  const ReminderDayConfig({
    required this.day, // 1 = Mon, 2 = Tue, ..., 7 = Sun
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final int day;
  final bool enabled;
  final int hour;
  final int minute;

  String dayName(bool isEn) {
    return switch (day) {
      1 => isEn ? 'Monday' : 'Senin',
      2 => isEn ? 'Tuesday' : 'Selasa',
      3 => isEn ? 'Wednesday' : 'Rabu',
      4 => isEn ? 'Thursday' : 'Kamis',
      5 => isEn ? 'Friday' : 'Jumat',
      6 => isEn ? 'Saturday' : 'Sabtu',
      7 => isEn ? 'Sunday' : 'Minggu',
      _ => '',
    };
  }

  String shortDayName(bool isEn) {
    return switch (day) {
      1 => isEn ? 'Mon' : 'Sen',
      2 => isEn ? 'Tue' : 'Sel',
      3 => isEn ? 'Wed' : 'Rab',
      4 => isEn ? 'Thu' : 'Kam',
      5 => isEn ? 'Fri' : 'Jum',
      6 => isEn ? 'Sat' : 'Sab',
      7 => isEn ? 'Sun' : 'Min',
      _ => '',
    };
  }

  ReminderDayConfig copyWith({
    bool? enabled,
    int? hour,
    int? minute,
  }) =>
      ReminderDayConfig(
        day: day,
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      };

  factory ReminderDayConfig.fromJson(Map<String, dynamic> json) => ReminderDayConfig(
        day: (json['day'] as num).toInt(),
        enabled: json['enabled'] as bool? ?? true,
        hour: (json['hour'] as num?)?.toInt() ?? 18,
        minute: (json['minute'] as num?)?.toInt() ?? 0,
      );

  static List<ReminderDayConfig> defaultDays({int hour = 18, int minute = 0}) => [
        for (var d = 1; d <= 7; d++)
          ReminderDayConfig(day: d, enabled: true, hour: hour, minute: minute),
      ];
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
    this.reminderCustomMode = false,
    this.reminderHour = 18,
    this.reminderMinute = 0,
    this.reminderDays = const [
      ReminderDayConfig(day: 1, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 2, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 3, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 4, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 5, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 6, enabled: true, hour: 18, minute: 0),
      ReminderDayConfig(day: 7, enabled: true, hour: 18, minute: 0),
    ],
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

  // Pengaturan Pengingat Latihan Harian / Mingguan
  final bool reminderEnabled;
  final bool reminderCustomMode;
  final int reminderHour;
  final int reminderMinute;
  final List<ReminderDayConfig> reminderDays;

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
    bool? reminderCustomMode,
    int? reminderHour,
    int? reminderMinute,
    List<ReminderDayConfig>? reminderDays,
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
        reminderCustomMode: reminderCustomMode ?? this.reminderCustomMode,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        reminderDays: reminderDays ?? this.reminderDays,
      );
}
