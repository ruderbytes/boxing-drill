import 'dart:async';
import 'dart:math';

import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter/services.dart';

/// Mesin drill: menjalankan ronde, memanggil combo, dan mengelola pause/stop.
/// Murni Dart; semua efek samping lewat port.
class DrillEngine {
  DrillEngine({
    required VoiceCoach voice,
    required BellPlayer bell,
    Random? random,
  })  : _voice = voice,
        _bell = bell,
        _random = random ?? Random();

  static const _tickInterval = Duration(milliseconds: 200);
  static const _sleepStep = Duration(milliseconds: 50);

  final VoiceCoach _voice;
  final BellPlayer _bell;
  final Random _random;
  final _controller = StreamController<DrillState>.broadcast();

  DrillState _state = const DrillState();
  Duration _remaining = Duration.zero;
  Timer? _clock;
  DateTime _lastTick = DateTime.now();
  bool _clockActive = false;
  bool _active = false;
  bool _paused = false;
  bool _stopped = false;
  Completer<void>? _resumeSignal;

  Stream<DrillState> get states => _controller.stream;
  DrillState get state => _state;

  /// Berjalan sampai drill selesai atau dihentikan.
  Future<void> start(DrillConfig config) async {
    assert(config.isTimerMode || config.combos.isNotEmpty, 'DrillConfig.combos must not be empty unless in timer mode');
    if (_active) return;
    _active = true;
    _stopped = false;
    _paused = false;
    _clockActive = false;
    _clock = Timer.periodic(_tickInterval, (_) => _tick());
    try {
      await _voice.prepare(config.settings.voiceLanguage);
      await _run(config);
    } finally {
      _clock?.cancel();
      _active = false;
      _paused = false;
      _emit(
        _stopped
            ? const DrillState()
            : DrillState(
                phase: DrillPhase.finished,
                round: _state.round,
                totalRounds: _state.totalRounds,
                isTimerMode: _state.isTimerMode,
              ),
      );
    }
  }

  void pause() {
    if (!_active || _paused) return;
    _paused = true;
    unawaited(_voice.stop());
    _emit(_state.copyWith(paused: true));
  }

  void resume() {
    if (!_active || !_paused) return;
    _paused = false;
    _releaseGate();
    _emit(_state.copyWith(paused: false));
  }

  void stop() {
    if (!_active) return;
    _stopped = true;
    _paused = false;
    unawaited(_voice.stop());
    _releaseGate();
  }

  Future<void> dispose() async {
    stop();
    _clock?.cancel();
    await _controller.close();
  }

  // ---------------------------------------------------------------- loop

  Future<void> _run(DrillConfig config) async {
    final s = config.settings;
    final combos = config.combos;
    var cursor = 0;

    if (s.prepSeconds > 0 && !_stopped) {
      _enter(DrillPhase.prep, 1, s, Duration(seconds: s.prepSeconds), isTimerMode: config.isTimerMode);
      _startClock();
      if (s.vibration) _haptic(HapticFeedback.mediumImpact);
      while (!_stopped && _remaining > Duration.zero) {
        await _sleep(const Duration(milliseconds: 100));
      }
      if (_stopped) return;
    }

    for (var round = 1; round <= s.rounds && !_stopped; round++) {
      _enter(DrillPhase.work, round, s, Duration(seconds: s.roundSeconds), isTimerMode: config.isTimerMode);
      _startClock();
      if (s.vibration) _haptic(HapticFeedback.heavyImpact);
      unawaited(_bell.ring());
      unawaited(_voice.announceRound(round));

      if (config.isTimerMode) {
        while (!_stopped && _remaining > Duration.zero) {
          await _sleep(const Duration(milliseconds: 100));
        }
      } else {
        while (!_stopped && _remaining > Duration.zero) {
          final combo =
              s.shuffle ? combos[_random.nextInt(combos.length)] : combos[cursor++ % combos.length];
          await _callCombo(combo, s);
          await _sleep(s.comboPause);
        }
      }
      if (_stopped) return;

      _clockActive = false;
      if (s.vibration) _haptic(HapticFeedback.heavyImpact);
      unawaited(_bell.ring());

      final hasNextRound = round < s.rounds;
      if (hasNextRound && s.restSeconds > 0) {
        _enter(DrillPhase.rest, round, s, Duration(seconds: s.restSeconds), isTimerMode: config.isTimerMode);
        _startClock();
        if (s.vibration) _haptic(HapticFeedback.mediumImpact);
        while (!_stopped && _remaining > Duration.zero) {
          await _sleep(const Duration(milliseconds: 100));
        }
      }
    }
    if (!_stopped) {
      _clockActive = false;
      if (s.vibration) _haptic(HapticFeedback.vibrate);
      unawaited(_voice.announceFinish());
    }
  }

  Future<void> _callCombo(Combo combo, DrillSettings s) async {
    _emit(_state.copyWith(combo: combo, activeIndex: -1));
    var i = 0;
    while (i < combo.punches.length && !_stopped && _remaining > Duration.zero) {
      await _gate();
      if (_stopped) return;

      _emit(_state.copyWith(activeIndex: i));
      if (s.vibration) _haptic(HapticFeedback.selectionClick);
      await _voice.speak(VoiceCue.of(combo.punches[i], s.stance), rate: s.speechRate);

      // Ucapan terpotong oleh pause: ulangi pukulan yang sama setelah lanjut.
      if (_paused) continue;

      i++;
      if (i < combo.punches.length) await _sleep(s.punchGap);
    }
    _emit(_state.copyWith(activeIndex: -1));
  }

  // ------------------------------------------------------------- helpers

  void _enter(
    DrillPhase phase,
    int round,
    DrillSettings s,
    Duration duration, {
    bool isTimerMode = false,
  }) {
    _remaining = duration;
    _clockActive = false;
    _emit(
      DrillState(
        phase: phase,
        round: round,
        totalRounds: s.rounds,
        remaining: duration,
        paused: _paused,
        isTimerMode: isTimerMode,
      ),
    );
  }

  void _startClock() {
    _lastTick = DateTime.now();
    _clockActive = true;
  }

  void _tick() {
    final now = DateTime.now();
    final elapsed = now.difference(_lastTick);
    _lastTick = now;
    if (!_clockActive || _paused || _stopped) return;

    _remaining = _remaining > elapsed ? _remaining - elapsed : Duration.zero;
    _emit(_state.copyWith(remaining: _remaining));
  }

  /// Menunggu selama [duration] waktu aktif (berhenti saat pause).
  Future<void> _sleep(Duration duration) async {
    var left = duration;
    while (left > Duration.zero && !_stopped) {
      await _gate();
      await Future<void>.delayed(_sleepStep);
      left -= _sleepStep;
    }
  }

  Future<void> _gate() async {
    while (_paused && !_stopped) {
      final signal = _resumeSignal ??= Completer<void>();
      await signal.future;
    }
  }

  void _releaseGate() {
    _resumeSignal?.complete();
    _resumeSignal = null;
  }

  void _haptic(Future<void> Function() action) {
    try {
      unawaited(action());
    } on Object {
      // Ignored in unit tests or devices without haptic engine
    }
  }

  void _emit(DrillState next) {
    _state = next;
    if (!_controller.isClosed) _controller.add(next);
  }
}
