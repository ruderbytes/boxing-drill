import 'dart:async';

import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

/// Memakai rekaman suara pelatih bila tersedia di
/// `assets/audio/voices/en/<cue>.mp3`, dan TTS Android bila tidak ada.
/// Voice instruktur selalu bahasa Inggris, apa pun bahasa UI yang dipilih.
class HybridVoiceCoach implements VoiceCoach {
  HybridVoiceCoach({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  static const _ttsTimeout = Duration(seconds: 4);
  static const _coachLanguage = VoiceLanguage.english;

  final FlutterTts _tts;
  final Map<VoiceCue, AudioPlayer> _clips = {};
  bool _prepared = false;
  bool _ttsInitialized = false;

  @override
  Future<void> prepare(VoiceLanguage language) async {
    if (!_ttsInitialized) {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setVolume(1.0);
      _ttsInitialized = true;
    }
    await _tts.setLanguage(_coachLanguage.ttsLocale);
    await _tts.setVolume(1.0);
    if (_prepared) return;

    await _disposeClips();
    await Future.wait(
      VoiceCue.values.map((cue) async {
        final player = AudioPlayer();
        try {
          await player.setAsset('assets/audio/voices/${_coachLanguage.code}/${cue.file}.mp3');
          await player.setVolume(1.0);
          _clips[cue] = player;
        } on Object {
          await player.dispose(); // Rekaman belum ada: pakai TTS.
        }
      }),
    );
    _prepared = true;
  }

  @override
  Future<void> speak(VoiceCue cue, {required double rate}) async {
    final clip = _clips[cue];
    if (clip != null) {
      await clip.setSpeed(rate);
      await clip.seek(Duration.zero);
      await clip.play(); // Selesai saat klip habis atau di-pause.
      return;
    }
    await _speakWithTts(cue.textFor(_coachLanguage), rate: rate);
  }

  @override
  Future<void> announceRound(int round) {
    return _speakWithTts('Round $round', rate: 1);
  }

  @override
  Future<void> announceFinish() {
    return _speakWithTts('Time', rate: 1);
  }

  @override
  Future<void> stop() async {
    await Future.wait<Object?>([
      _tts.stop(),
      for (final clip in _clips.values) clip.pause(),
    ]);
  }

  Future<void> dispose() => _disposeClips();

  Future<void> _speakWithTts(String text, {required double rate}) async {
    // Skala flutter_tts di Android: 0.5 = kecepatan normal.
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate((rate * 0.5).clamp(0.1, 1.0));
    await _tts.speak(text).timeout(_ttsTimeout, onTimeout: () => null);
  }

  Future<void> _disposeClips() async {
    await Future.wait(_clips.values.map((p) => p.dispose()));
    _clips.clear();
    _prepared = false;
  }
}
