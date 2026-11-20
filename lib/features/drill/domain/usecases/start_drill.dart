import 'dart:async';
import 'dart:developer' as developer;

import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';
import 'package:combo_caller/features/drill/domain/drill_engine.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:combo_caller/features/settings/domain/repositories/settings_repository.dart';

class NoActiveCombosException implements Exception {
  const NoActiveCombosException();
}

/// Menyusun konfigurasi dari penyimpanan, membuka sesi latar belakang,
/// lalu menjalankan engine tanpa menunggu drill selesai.
class StartDrill {
  const StartDrill({
    required DrillEngine engine,
    required BackgroundSession session,
    required SettingsRepository settings,
    required ComboRepository combos,
  })  : _engine = engine,
        _session = session,
        _settings = settings,
        _combos = combos;

  final DrillEngine _engine;
  final BackgroundSession _session;
  final SettingsRepository _settings;
  final ComboRepository _combos;

  Future<void> call({bool isTimerMode = false}) async {
    final rawSettings = await _settings.load();
    final settings = rawSettings.forMode(isTimerMode);
    final active = (await _combos.load()).where((c) => c.enabled).toList();
    if (!isTimerMode && active.isEmpty) throw const NoActiveCombosException();

    await _session.open();
    unawaited(
      _engine
          .start(DrillConfig(settings: settings, combos: active, isTimerMode: isTimerMode))
          .catchError((Object error, StackTrace stack) {
        developer.log('Drill failed', error: error, stackTrace: stack);
      }).whenComplete(_session.close),
    );
  }
}
