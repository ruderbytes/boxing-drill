import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';

/// Kata yang diucapkan pelatih. Hook dan uppercut bergantung pada kuda-kuda.
enum VoiceCue {
  jab('jab', 'jab'),
  cross('cross', 'cross'),
  leftHook('left_hook', 'left hook'),
  rightHook('right_hook', 'right hook'),
  leftUppercut('left_uppercut', 'left uppercut'),
  rightUppercut('right_uppercut', 'right uppercut'),
  slip('slip', 'slip'),
  roll('roll', 'roll'),
  block('block', 'block');

  const VoiceCue(this.file, this.text);

  /// Nama berkas rekaman: `assets/audio/voices/<lang>/<file>.mp3`
  final String file;

  /// Teks untuk TTS cadangan dan tampilan layar.
  final String text;

  static VoiceCue of(Punch punch, Stance stance) {
    final orthodox = stance == Stance.orthodox;
    return switch (punch) {
      Punch.jab => VoiceCue.jab,
      Punch.cross => VoiceCue.cross,
      Punch.leadHook => orthodox ? VoiceCue.leftHook : VoiceCue.rightHook,
      Punch.rearHook => orthodox ? VoiceCue.rightHook : VoiceCue.leftHook,
      Punch.leadUppercut => orthodox ? VoiceCue.leftUppercut : VoiceCue.rightUppercut,
      Punch.rearUppercut => orthodox ? VoiceCue.rightUppercut : VoiceCue.leftUppercut,
      Punch.slip => VoiceCue.slip,
      Punch.roll => VoiceCue.roll,
      Punch.block => VoiceCue.block,
    };
  }
}
