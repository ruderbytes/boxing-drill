import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';

/// Pelatih yang menyebut pukulan. Future selesai saat ucapan selesai atau dihentikan.
abstract interface class VoiceCoach {
  Future<void> prepare(VoiceLanguage language);
  Future<void> speak(VoiceCue cue, {required double rate});
  Future<void> announceRound(int round);
  Future<void> announceFinish();
  Future<void> stop();
}

abstract interface class BellPlayer {
  Future<void> ring();
}

enum SessionCommand { play, pause, stop }

/// Jembatan ke sistem (foreground service, notifikasi, tombol earbud, telepon).
abstract interface class BackgroundSession {
  /// Perintah dari notifikasi, tombol earbud/Bluetooth, atau interupsi audio.
  Stream<SessionCommand> get commands;

  Future<void> open();
  Future<void> publish({
    required String title,
    required String subtitle,
    required bool playing,
  });
  Future<void> close();
}
