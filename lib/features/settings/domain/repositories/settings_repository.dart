import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';

abstract interface class SettingsRepository {
  Future<DrillSettings> load();
  Future<void> save(DrillSettings settings);
}

abstract interface class PresetRepository {
  /// Preset bawaan + preset buatan pengguna.
  Future<List<Preset>> load();

  /// Hanya preset non-bawaan yang disimpan.
  Future<void> save(List<Preset> presets);

  Future<Preset?> loadCustomPreset();
  Future<void> saveCustomPreset(Preset preset);

  Future<String?> loadActivePresetId();
  Future<void> saveActivePresetId(String id);
}
