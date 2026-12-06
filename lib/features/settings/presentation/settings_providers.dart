import 'dart:async';

import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/settings/data/reminder_service.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, DrillSettings>(SettingsNotifier.new);

class SettingsNotifier extends AsyncNotifier<DrillSettings> {
  @override
  Future<DrillSettings> build() async {
    final settings = await ref.watch(settingsRepositoryProvider).load();
    unawaited(ReminderService.instance.syncReminder(settings));
    return settings;
  }

  Future<void> change(DrillSettings Function(DrillSettings current) update) async {
    final next = update(await future);
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
    unawaited(ReminderService.instance.syncReminder(next));
  }

  Future<void> applyPreset(Preset preset) => change(preset.applyTo);
}

final presetsProvider =
    AsyncNotifierProvider<PresetsNotifier, List<Preset>>(PresetsNotifier.new);

class PresetsNotifier extends AsyncNotifier<List<Preset>> {
  @override
  Future<List<Preset>> build() => ref.watch(presetRepositoryProvider).load();

  Future<void> saveFrom(DrillSettings settings, String name) async {
    final preset = Preset.fromSettings(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      settings: settings,
    );
    await _update((list) => [...list, preset]);
  }

  Future<void> remove(String id) =>
      _update((list) => list.where((p) => p.id != id).toList());

  Future<void> _update(List<Preset> Function(List<Preset>) change) async {
    final next = change(await future);
    state = AsyncData(next);
    await ref.read(presetRepositoryProvider).save(next);
  }
}

/// Mode tampilan aplikasi: ikut sistem, terang, atau gelap. Persisten.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'themeMode.v1';

  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_key),
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, mode.name);
  }
}

/// Mode latihan: dengan combo bersuara, atau timer ronde saja. Persisten.
enum DrillMode { combo, timer }

final drillModeProvider = NotifierProvider<DrillModeNotifier, DrillMode>(DrillModeNotifier.new);

class DrillModeNotifier extends Notifier<DrillMode> {
  static const _key = 'drillMode.v1';

  @override
  DrillMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return DrillMode.values.firstWhere(
      (m) => m.name == prefs.getString(_key),
      orElse: () => DrillMode.combo,
    );
  }

  Future<void> setMode(DrillMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, mode.name);
  }
}
