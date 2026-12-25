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

/// Status status pengguna PRO (IAP unlock)
final isProUserProvider = StateProvider<bool>((ref) => false);

enum PresetType { quickSetup, custom, builtIn, user }

@immutable
class PresetState {
  const PresetState({
    required this.activePresetId,
    required this.activeSettings,
    required this.presets,
    required this.customPreset,
    required this.quickSetupSettings,
    this.isEdited = false,
    this.sourceBuiltInName,
    this.sourceBuiltInId,
  });

  final String activePresetId;
  final DrillSettings activeSettings;
  final List<Preset> presets;
  final Preset customPreset;
  final DrillSettings quickSetupSettings;
  final bool isEdited;
  final String? sourceBuiltInName;
  final String? sourceBuiltInId;

  PresetType get activeType {
    if (activePresetId == 'quick-setup') return PresetType.quickSetup;
    if (activePresetId == 'custom') return PresetType.custom;
    final p = presets.firstWhere(
      (item) => item.id == activePresetId,
      orElse: () => Preset.builtIns.first,
    );
    return p.builtIn ? PresetType.builtIn : PresetType.user;
  }

  Preset? get activePreset {
    if (activePresetId == 'quick-setup') {
      return Preset(
        id: 'quick-setup',
        name: 'Quick Setup',
        rounds: quickSetupSettings.rounds,
        roundSeconds: quickSetupSettings.roundSeconds,
        restSeconds: quickSetupSettings.restSeconds,
        comboPauseSeconds: quickSetupSettings.comboPauseSeconds,
        punchGapSeconds: quickSetupSettings.punchGapSeconds,
        shuffle: quickSetupSettings.shuffle,
      );
    }
    if (activePresetId == 'custom') {
      return customPreset;
    }
    try {
      return presets.firstWhere((p) => p.id == activePresetId);
    } catch (_) {
      return customPreset;
    }
  }

  PresetState copyWith({
    String? activePresetId,
    DrillSettings? activeSettings,
    List<Preset>? presets,
    Preset? customPreset,
    DrillSettings? quickSetupSettings,
    bool? isEdited,
    String? Function()? sourceBuiltInName,
    String? Function()? sourceBuiltInId,
  }) {
    return PresetState(
      activePresetId: activePresetId ?? this.activePresetId,
      activeSettings: activeSettings ?? this.activeSettings,
      presets: presets ?? this.presets,
      customPreset: customPreset ?? this.customPreset,
      quickSetupSettings: quickSetupSettings ?? this.quickSetupSettings,
      isEdited: isEdited ?? this.isEdited,
      sourceBuiltInName:
          sourceBuiltInName != null ? sourceBuiltInName() : this.sourceBuiltInName,
      sourceBuiltInId:
          sourceBuiltInId != null ? sourceBuiltInId() : this.sourceBuiltInId,
    );
  }
}

final presetStateProvider =
    AsyncNotifierProvider<PresetStateNotifier, PresetState>(PresetStateNotifier.new);

class PresetStateNotifier extends AsyncNotifier<PresetState> {
  static const _quickSetupDefault = DrillSettings(
    rounds: 3,
    roundSeconds: 180,
    restSeconds: 60,
    prepSeconds: 5,
    comboPauseSeconds: 2.0,
    punchGapSeconds: 0.6,
    shuffle: true,
  );

  @override
  Future<PresetState> build() async {
    final repo = ref.watch(presetRepositoryProvider);
    final presets = await repo.load();
    final savedCustom = await repo.loadCustomPreset();
    final savedActiveId = await repo.loadActivePresetId();

    final customPreset = savedCustom ??
        const Preset(
          id: 'custom',
          name: 'Custom',
          rounds: 3,
          roundSeconds: 180,
          restSeconds: 60,
          comboPauseSeconds: 2.0,
          punchGapSeconds: 0.6,
          shuffle: true,
        );

    final activeId = savedActiveId ?? 'custom';

    DrillSettings initialActive;
    if (activeId == 'quick-setup') {
      initialActive = _quickSetupDefault;
    } else if (activeId == 'custom') {
      initialActive = customPreset.applyTo(const DrillSettings());
    } else {
      final p = presets.firstWhere((item) => item.id == activeId, orElse: () => customPreset);
      initialActive = p.applyTo(const DrillSettings());
    }

    // Sync active values to settingsProvider so workout uses them immediately!
    unawaited(ref.read(settingsProvider.notifier).change((s) => s.copyWith(
          rounds: initialActive.rounds,
          roundSeconds: initialActive.roundSeconds,
          restSeconds: initialActive.restSeconds,
          prepSeconds: initialActive.prepSeconds,
          comboPauseSeconds: initialActive.comboPauseSeconds,
          punchGapSeconds: initialActive.punchGapSeconds,
          shuffle: initialActive.shuffle,
        )));

    return PresetState(
      activePresetId: activeId,
      activeSettings: initialActive,
      presets: presets,
      customPreset: customPreset,
      quickSetupSettings: _quickSetupDefault,
    );
  }

  Future<void> selectPreset(String id) async {
    final curr = await future;
    if (curr.activePresetId == id && !curr.isEdited) return;

    final repo = ref.read(presetRepositoryProvider);
    DrillSettings nextSettings;

    if (id == 'quick-setup') {
      nextSettings = curr.quickSetupSettings;
    } else if (id == 'custom') {
      nextSettings = curr.customPreset.applyTo(curr.activeSettings);
    } else {
      final target = curr.presets.firstWhere((p) => p.id == id, orElse: () => curr.customPreset);
      nextSettings = target.applyTo(curr.activeSettings);
    }

    await repo.saveActivePresetId(id);

    // Sync with settingsProvider
    await ref.read(settingsProvider.notifier).change((s) => s.copyWith(
          rounds: nextSettings.rounds,
          roundSeconds: nextSettings.roundSeconds,
          restSeconds: nextSettings.restSeconds,
          prepSeconds: nextSettings.prepSeconds,
          comboPauseSeconds: nextSettings.comboPauseSeconds,
          punchGapSeconds: nextSettings.punchGapSeconds,
          shuffle: nextSettings.shuffle,
        ));

    state = AsyncData(curr.copyWith(
      activePresetId: id,
      activeSettings: nextSettings,
      isEdited: false,
      sourceBuiltInName: () => null,
      sourceBuiltInId: () => null,
    ));
  }

  Future<void> updateActiveSettings(DrillSettings Function(DrillSettings) update) async {
    final curr = await future;
    final nextSettings = update(curr.activeSettings);
    final repo = ref.read(presetRepositoryProvider);

    // Sync with settingsProvider
    await ref.read(settingsProvider.notifier).change((s) => s.copyWith(
          rounds: nextSettings.rounds,
          roundSeconds: nextSettings.roundSeconds,
          restSeconds: nextSettings.restSeconds,
          prepSeconds: nextSettings.prepSeconds,
          comboPauseSeconds: nextSettings.comboPauseSeconds,
          punchGapSeconds: nextSettings.punchGapSeconds,
          shuffle: nextSettings.shuffle,
        ));

    final type = curr.activeType;

    if (type == PresetType.builtIn) {
      // Auto-switch to Custom!
      final sourcePreset = curr.activePreset!;
      final newCustom = Preset.fromSettings(
        id: 'custom',
        name: 'Custom',
        settings: nextSettings,
      );
      await repo.saveCustomPreset(newCustom);
      await repo.saveActivePresetId('custom');

      state = AsyncData(curr.copyWith(
        activePresetId: 'custom',
        activeSettings: nextSettings,
        customPreset: newCustom,
        isEdited: false,
        sourceBuiltInName: () => sourcePreset.nameFor(VoiceLanguage.english),
        sourceBuiltInId: () => sourcePreset.id,
      ));
    } else if (type == PresetType.custom) {
      final newCustom = Preset.fromSettings(
        id: 'custom',
        name: 'Custom',
        settings: nextSettings,
      );
      await repo.saveCustomPreset(newCustom);

      state = AsyncData(curr.copyWith(
        activeSettings: nextSettings,
        customPreset: newCustom,
        isEdited: false,
      ));
    } else if (type == PresetType.quickSetup) {
      state = AsyncData(curr.copyWith(
        activeSettings: nextSettings,
        quickSetupSettings: nextSettings,
        isEdited: true,
      ));
    } else if (type == PresetType.user) {
      state = AsyncData(curr.copyWith(
        activeSettings: nextSettings,
        isEdited: true,
      ));
    }
  }

  String? validatePresetName(String name, {String? excludePresetId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'Preset name is required.';
    }
    final lower = trimmed.toLowerCase();
    if (lower == 'custom' || lower == 'quick setup') {
      return 'Name "$trimmed" is reserved.';
    }
    final curr = state.value;
    if (curr != null) {
      for (final p in curr.presets) {
        if (p.id != excludePresetId && p.name.trim().toLowerCase() == lower) {
          return 'A preset with name "$trimmed" already exists.';
        }
      }
    }
    return null;
  }

  Future<void> resetQuickSetup() async {
    await updateActiveSettings((s) => s.copyWith(
          rounds: _quickSetupDefault.rounds,
          roundSeconds: _quickSetupDefault.roundSeconds,
          restSeconds: _quickSetupDefault.restSeconds,
          prepSeconds: _quickSetupDefault.prepSeconds,
          comboPauseSeconds: _quickSetupDefault.comboPauseSeconds,
          punchGapSeconds: _quickSetupDefault.punchGapSeconds,
          shuffle: _quickSetupDefault.shuffle,
        ));
    if (state.value != null) {
      state = AsyncData(state.value!.copyWith(isEdited: false));
    }
  }

  Future<void> resetCustom() async {
    const resetCustomPreset = Preset(
      id: 'custom',
      name: 'Custom',
      rounds: 3,
      roundSeconds: 180,
      restSeconds: 60,
      comboPauseSeconds: 2.0,
      punchGapSeconds: 0.6,
      shuffle: true,
    );
    final repo = ref.read(presetRepositoryProvider);
    await repo.saveCustomPreset(resetCustomPreset);
    await selectPreset('custom');
  }

  Future<void> restoreBuiltIn() async {
    final curr = await future;
    if (curr.sourceBuiltInId != null) {
      await selectPreset(curr.sourceBuiltInId!);
    }
  }

  Future<void> saveAsPreset(String name) async {
    final curr = await future;
    final repo = ref.read(presetRepositoryProvider);
    final newPreset = Preset.fromSettings(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      settings: curr.activeSettings,
    );
    final newPresets = [...curr.presets, newPreset];
    await repo.save(newPresets);
    await repo.saveActivePresetId(newPreset.id);

    state = AsyncData(curr.copyWith(
      presets: newPresets,
      activePresetId: newPreset.id,
      isEdited: false,
      sourceBuiltInName: () => null,
      sourceBuiltInId: () => null,
    ));
  }

  Future<void> updateUserPreset() async {
    final curr = await future;
    if (curr.activeType != PresetType.user) return;
    final repo = ref.read(presetRepositoryProvider);
    final updatedList = curr.presets.map((p) {
      if (p.id == curr.activePresetId) {
        return Preset.fromSettings(
          id: p.id,
          name: p.name,
          settings: curr.activeSettings,
        );
      }
      return p;
    }).toList();

    await repo.save(updatedList);
    state = AsyncData(curr.copyWith(
      presets: updatedList,
      isEdited: false,
    ));
  }

  Future<void> duplicatePreset(String name) async {
    final curr = await future;
    final repo = ref.read(presetRepositoryProvider);
    final newPreset = Preset.fromSettings(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      settings: curr.activeSettings,
    );
    final newPresets = [...curr.presets, newPreset];
    await repo.save(newPresets);
    await repo.saveActivePresetId(newPreset.id);

    state = AsyncData(curr.copyWith(
      presets: newPresets,
      activePresetId: newPreset.id,
      isEdited: false,
      sourceBuiltInName: () => null,
      sourceBuiltInId: () => null,
    ));
  }

  Future<void> renameUserPreset(String id, String newName) async {
    final curr = await future;
    final repo = ref.read(presetRepositoryProvider);
    final updatedList = curr.presets.map((p) {
      if (p.id == id) {
        return p.copyWith(name: newName.trim());
      }
      return p;
    }).toList();

    await repo.save(updatedList);
    state = AsyncData(curr.copyWith(presets: updatedList));
  }

  Future<void> deleteUserPreset(String id) async {
    final curr = await future;
    final repo = ref.read(presetRepositoryProvider);
    final targetPreset = curr.presets.firstWhere((p) => p.id == id, orElse: () => curr.customPreset);
    final updatedList = curr.presets.where((p) => p.id != id).toList();
    await repo.save(updatedList);

    if (curr.activePresetId == id) {
      // Switched to Custom with same values!
      final newCustom = Preset.fromSettings(
        id: 'custom',
        name: 'Custom',
        settings: targetPreset.applyTo(curr.activeSettings),
      );
      await repo.saveCustomPreset(newCustom);
      await repo.saveActivePresetId('custom');

      state = AsyncData(curr.copyWith(
        presets: updatedList,
        activePresetId: 'custom',
        activeSettings: newCustom.applyTo(curr.activeSettings),
        customPreset: newCustom,
        isEdited: false,
      ));
    } else {
      state = AsyncData(curr.copyWith(presets: updatedList));
    }
  }
}
