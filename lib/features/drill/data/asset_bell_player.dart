import 'dart:async';

import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

class AssetBellPlayer implements BellPlayer {
  final _player = AudioPlayer();
  bool _loaded = false;

  @override
  Future<void> ring() async {
    try {
      if (!_loaded) {
        await _player.setAsset('assets/audio/bell.wav');
        await _player.setVolume(1.0);
        _loaded = true;
      }
      await _player.seek(Duration.zero);
      unawaited(_player.play());
    } on Object {
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  Future<void> dispose() => _player.dispose();
}
