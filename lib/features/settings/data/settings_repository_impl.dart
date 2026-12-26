import 'dart:convert';

import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';
import 'package:combo_caller/features/settings/domain/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  static const _key = 'settings.v1';
  final SharedPreferences _prefs;

  @override
  Future<DrillSettings> load() async {
    const defaults = DrillSettings();
    final raw = _prefs.getString(_key);
    var settings = defaults;
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        List<ReminderDayConfig> days = defaults.reminderDays;
        if (m['reminderDays'] != null) {
          try {
            days = (m['reminderDays'] as List<dynamic>)
                .map((e) => ReminderDayConfig.fromJson(e as Map<String, dynamic>))
                .toList();
          } on Object {
            days = defaults.reminderDays;
          }
        }

        settings = DrillSettings(
          rounds: (m['rounds'] as num?)?.toInt() ?? defaults.rounds,
          roundSeconds: (m['roundSeconds'] as num?)?.toInt() ?? defaults.roundSeconds,
          restSeconds: (m['restSeconds'] as num?)?.toInt() ?? defaults.restSeconds,
          prepSeconds: (m['prepSeconds'] as num?)?.toInt() ?? defaults.prepSeconds,
          comboPauseSeconds:
              (m['comboPauseSeconds'] as num?)?.toDouble() ?? defaults.comboPauseSeconds,
          punchGapSeconds:
              (m['punchGapSeconds'] as num?)?.toDouble() ?? defaults.punchGapSeconds,
          speechRate: (m['speechRate'] as num?)?.toDouble() ?? defaults.speechRate,
          stance: Stance.values.asNameMap()[m['stance']] ?? defaults.stance,
          shuffle: m['shuffle'] as bool? ?? defaults.shuffle,
          voiceLanguage:
              VoiceLanguage.values.asNameMap()[m['voiceLanguage']] ?? defaults.voiceLanguage,
          vibration: m['vibration'] as bool? ?? defaults.vibration,
          timerRounds: (m['timerRounds'] as num?)?.toInt() ?? defaults.timerRounds,
          timerRoundSeconds:
              (m['timerRoundSeconds'] as num?)?.toInt() ?? defaults.timerRoundSeconds,
          timerRestSeconds:
              (m['timerRestSeconds'] as num?)?.toInt() ?? defaults.timerRestSeconds,
          timerPrepSeconds:
              (m['timerPrepSeconds'] as num?)?.toInt() ?? defaults.timerPrepSeconds,
          reminderEnabled: m['reminderEnabled'] as bool? ?? defaults.reminderEnabled,
          reminderCustomMode: m['reminderCustomMode'] as bool? ?? defaults.reminderCustomMode,
          reminderHour: (m['reminderHour'] as num?)?.toInt() ?? defaults.reminderHour,
          reminderMinute: (m['reminderMinute'] as num?)?.toInt() ?? defaults.reminderMinute,
          reminderDays: days,
        );
      } on Object {
        settings = defaults;
      }
    }

    // Apply active preset if saved
    final activeId = _prefs.getString('active_preset_id.v1');
    if (activeId != null && activeId != 'quick-setup') {
      Preset? activePreset;
      if (activeId == 'custom') {
        final customRaw = _prefs.getString('custom_preset.v1');
        if (customRaw != null) {
          try {
            activePreset = _decodePreset(jsonDecode(customRaw) as Map<String, dynamic>);
          } on Object {
            activePreset = null;
          }
        }
      } else {
        final userPresets = <Preset>[];
        final rawUserPresets = _prefs.getString('presets.v1');
        if (rawUserPresets != null) {
          try {
            for (final item in jsonDecode(rawUserPresets) as List<dynamic>) {
              userPresets.add(_decodePreset(item as Map<String, dynamic>));
            }
          } on Object {
            userPresets.clear();
          }
        }
        final allPresets = [...Preset.builtIns, ...userPresets];
        try {
          activePreset = allPresets.firstWhere((p) => p.id == activeId);
        } on Object {
          activePreset = null;
        }
      }

      if (activePreset != null) {
        settings = activePreset.applyTo(settings);
      }
    }

    return settings;
  }

  static Preset _decodePreset(Map<String, dynamic> m) => Preset(
        id: m['id'] as String,
        name: m['name'] as String,
        rounds: (m['rounds'] as num).toInt(),
        roundSeconds: (m['roundSeconds'] as num).toInt(),
        restSeconds: (m['restSeconds'] as num).toInt(),
        prepSeconds: (m['prepSeconds'] as num?)?.toInt() ?? 5,
        comboPauseSeconds: (m['comboPauseSeconds'] as num).toDouble(),
        punchGapSeconds: (m['punchGapSeconds'] as num).toDouble(),
        shuffle: m['shuffle'] as bool? ?? true,
        isPro: m['isPro'] as bool? ?? false,
      );

  @override
  Future<void> save(DrillSettings s) async {
    await _prefs.setString(
      _key,
      jsonEncode({
        'rounds': s.rounds,
        'roundSeconds': s.roundSeconds,
        'restSeconds': s.restSeconds,
        'prepSeconds': s.prepSeconds,
        'comboPauseSeconds': s.comboPauseSeconds,
        'punchGapSeconds': s.punchGapSeconds,
        'speechRate': s.speechRate,
        'stance': s.stance.name,
        'shuffle': s.shuffle,
        'voiceLanguage': s.voiceLanguage.name,
        'vibration': s.vibration,
        'timerRounds': s.timerRounds,
        'timerRoundSeconds': s.timerRoundSeconds,
        'timerRestSeconds': s.timerRestSeconds,
        'timerPrepSeconds': s.timerPrepSeconds,
        'reminderEnabled': s.reminderEnabled,
        'reminderCustomMode': s.reminderCustomMode,
        'reminderHour': s.reminderHour,
        'reminderMinute': s.reminderMinute,
        'reminderDays': s.reminderDays.map((d) => d.toJson()).toList(),
      }),
    );
  }
}

class SharedPrefsPresetRepository implements PresetRepository {
  SharedPrefsPresetRepository(this._prefs);

  static const _key = 'presets.v1';
  static const _customKey = 'custom_preset.v1';
  static const _activeIdKey = 'active_preset_id.v1';
  final SharedPreferences _prefs;

  @override
  Future<List<Preset>> load() async {
    final raw = _prefs.getString(_key);
    final user = <Preset>[];
    if (raw != null) {
      try {
        for (final item in jsonDecode(raw) as List<dynamic>) {
          user.add(_decode(item as Map<String, dynamic>));
        }
      } on Object {
        user.clear();
      }
    }
    return [...Preset.builtIns, ...user];
  }

  @override
  Future<void> save(List<Preset> presets) async {
    final user = presets.where((p) => !p.builtIn).map(_encode).toList();
    await _prefs.setString(_key, jsonEncode(user));
  }

  @override
  Future<Preset?> loadCustomPreset() async {
    final raw = _prefs.getString(_customKey);
    if (raw == null) return null;
    try {
      return _decode(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveCustomPreset(Preset preset) async {
    await _prefs.setString(_customKey, jsonEncode(_encode(preset)));
  }

  @override
  Future<String?> loadActivePresetId() async {
    return _prefs.getString(_activeIdKey);
  }

  @override
  Future<void> saveActivePresetId(String id) async {
    await _prefs.setString(_activeIdKey, id);
  }

  Map<String, Object> _encode(Preset p) => {
        'id': p.id,
        'name': p.name,
        'rounds': p.rounds,
        'roundSeconds': p.roundSeconds,
        'restSeconds': p.restSeconds,
        'prepSeconds': p.prepSeconds,
        'comboPauseSeconds': p.comboPauseSeconds,
        'punchGapSeconds': p.punchGapSeconds,
        'shuffle': p.shuffle,
        'isPro': p.isPro,
      };

  Preset _decode(Map<String, dynamic> m) => Preset(
        id: m['id'] as String,
        name: m['name'] as String,
        rounds: (m['rounds'] as num).toInt(),
        roundSeconds: (m['roundSeconds'] as num).toInt(),
        restSeconds: (m['restSeconds'] as num).toInt(),
        prepSeconds: (m['prepSeconds'] as num?)?.toInt() ?? 5,
        comboPauseSeconds: (m['comboPauseSeconds'] as num).toDouble(),
        punchGapSeconds: (m['punchGapSeconds'] as num).toDouble(),
        shuffle: m['shuffle'] as bool? ?? true,
        isPro: m['isPro'] as bool? ?? false,
      );
}
