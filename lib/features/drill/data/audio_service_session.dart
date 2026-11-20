import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:permission_handler/permission_handler.dart';

/// Handler audio_service: menjalankan foreground service, notifikasi
/// (pause/stop) dan menerima tombol earbud/Bluetooth.
class DrillAudioHandler extends BaseAudioHandler {
  final _commands = StreamController<SessionCommand>.broadcast();

  Stream<SessionCommand> get commands => _commands.stream;

  @override
  Future<void> play() async => _commands.add(SessionCommand.play);

  @override
  Future<void> pause() async => _commands.add(SessionCommand.pause);

  @override
  Future<void> stop() async => _commands.add(SessionCommand.stop);

  void show({required String title, required String subtitle, required bool playing}) {
    mediaItem.add(MediaItem(id: 'drill', title: title, artist: subtitle));
    playbackState.add(
      PlaybackState(
        controls: [playing ? MediaControl.pause : MediaControl.play, MediaControl.stop],
        systemActions: const {MediaAction.play, MediaAction.pause, MediaAction.stop},
        androidCompactActionIndices: const [0, 1],
        processingState: AudioProcessingState.ready,
        playing: playing,
      ),
    );
  }

  /// Menghentikan foreground service dan menghapus notifikasi.
  void shutdown() {
    playbackState.add(
      playbackState.value.copyWith(processingState: AudioProcessingState.idle, playing: false),
    );
  }
}

class AudioServiceBackgroundSession implements BackgroundSession {
  AudioServiceBackgroundSession(this._handler) {
    _handler.commands.listen(_commands.add);
  }

  final DrillAudioHandler _handler;
  final _commands = StreamController<SessionCommand>.broadcast();
  final _interruptionSubscriptions = <StreamSubscription<Object?>>[];

  @override
  Stream<SessionCommand> get commands => _commands.stream;

  @override
  Future<void> open() async {
    await Permission.notification.request();

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionMode: AVAudioSessionMode.spokenAudio,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.speech,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
      androidWillPauseWhenDucked: false,
    )); // Media stream + ducking musik.
    await session.setActive(true);

    await _cancelInterruptionListeners();
    _interruptionSubscriptions
      ..add(
        session.interruptionEventStream.listen((event) {
          // Telepon/alarm mengambil fokus penuh -> pause. Duck ditangani sistem.
          if (event.begin && event.type != AudioInterruptionType.duck) {
            _commands.add(SessionCommand.pause);
          }
        }),
      )
      ..add(
        // Earbud dicabut.
        session.becomingNoisyEventStream.listen((_) => _commands.add(SessionCommand.pause)),
      );
  }

  @override
  Future<void> publish({
    required String title,
    required String subtitle,
    required bool playing,
  }) async =>
      _handler.show(title: title, subtitle: subtitle, playing: playing);

  @override
  Future<void> close() async {
    _handler.shutdown();
    await _cancelInterruptionListeners();
    final session = await AudioSession.instance;
    await session.setActive(false);
  }

  Future<void> _cancelInterruptionListeners() async {
    for (final s in _interruptionSubscriptions) {
      await s.cancel();
    }
    _interruptionSubscriptions.clear();
  }
}
