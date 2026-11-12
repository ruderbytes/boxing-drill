import 'package:combo_caller/features/combos/data/combo_repository_impl.dart';
import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';
import 'package:combo_caller/features/drill/data/asset_bell_player.dart';
import 'package:combo_caller/features/drill/data/hybrid_voice_coach.dart';
import 'package:combo_caller/features/drill/domain/drill_engine.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:combo_caller/features/drill/domain/usecases/start_drill.dart';
import 'package:combo_caller/features/settings/data/settings_repository_impl.dart';
import 'package:combo_caller/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dioverride di main().
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider in main()'),
);

/// Dioverride di main().
final backgroundSessionProvider = Provider<BackgroundSession>(
  (ref) => throw UnimplementedError('Override backgroundSessionProvider in main()'),
);

final comboRepositoryProvider = Provider<ComboRepository>(
  (ref) => SharedPrefsComboRepository(ref.watch(sharedPreferencesProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SharedPrefsSettingsRepository(ref.watch(sharedPreferencesProvider)),
);

final presetRepositoryProvider = Provider<PresetRepository>(
  (ref) => SharedPrefsPresetRepository(ref.watch(sharedPreferencesProvider)),
);

final voiceCoachProvider = Provider<VoiceCoach>((ref) {
  final coach = HybridVoiceCoach();
  ref.onDispose(coach.dispose);
  return coach;
});

final bellPlayerProvider = Provider<BellPlayer>((ref) {
  final bell = AssetBellPlayer();
  ref.onDispose(bell.dispose);
  return bell;
});

final drillEngineProvider = Provider<DrillEngine>((ref) {
  final engine = DrillEngine(
    voice: ref.watch(voiceCoachProvider),
    bell: ref.watch(bellPlayerProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final startDrillProvider = Provider<StartDrill>(
  (ref) => StartDrill(
    engine: ref.watch(drillEngineProvider),
    session: ref.watch(backgroundSessionProvider),
    settings: ref.watch(settingsRepositoryProvider),
    combos: ref.watch(comboRepositoryProvider),
  ),
);
