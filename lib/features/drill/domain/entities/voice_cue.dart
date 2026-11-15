import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';

/// Kata yang diucapkan pelatih. Hook dan uppercut bergantung pada kuda-kuda.
/// Gerakan tanpa rekaman otomatis memakai TTS.
enum VoiceCue {
  jab('jab', 'jab'),
  cross('cross', 'cross'),
  leftHook('left_hook', 'left hook'),
  rightHook('right_hook', 'right hook'),
  leftUppercut('left_uppercut', 'left uppercut'),
  rightUppercut('right_uppercut', 'right uppercut'),
  overhand('overhand', 'overhand'),
  bodyHook('body_hook', 'body hook'),
  bodyCross('body_cross', 'body cross'),
  bodyUppercut('body_uppercut', 'body uppercut'),
  slip('slip', 'slip'),
  roll('roll', 'roll'),
  block('block', 'block'),
  parry('parry', 'parry'),
  catching('catch', 'catch'),
  duck('duck', 'duck'),
  weave('weave', 'weave'),
  pullBack('pull_back', 'pull back'),
  shoulderRoll('shoulder_roll', 'shoulder roll'),
  cover('cover', 'cover'),
  forward('forward', 'forward'),
  backward('backward', 'backward'),
  left('left', 'left'),
  right('right', 'right'),
  pivotLeft('pivot_left', 'pivot left'),
  pivotRight('pivot_right', 'pivot right'),
  stepIn('step_in', 'step in'),
  stepOut('step_out', 'step out'),
  shuffle('shuffle', 'shuffle'),
  circleLeft('circle_left', 'circle left'),
  circleRight('circle_right', 'circle right');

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
      Punch.overhand => VoiceCue.overhand,
      Punch.bodyHook => VoiceCue.bodyHook,
      Punch.bodyCross => VoiceCue.bodyCross,
      Punch.bodyUppercut => VoiceCue.bodyUppercut,
      Punch.slip => VoiceCue.slip,
      Punch.roll => VoiceCue.roll,
      Punch.block => VoiceCue.block,
      Punch.parry => VoiceCue.parry,
      Punch.catchMove => VoiceCue.catching,
      Punch.duck => VoiceCue.duck,
      Punch.weave => VoiceCue.weave,
      Punch.pullBack => VoiceCue.pullBack,
      Punch.shoulderRoll => VoiceCue.shoulderRoll,
      Punch.cover => VoiceCue.cover,
      Punch.forward => VoiceCue.forward,
      Punch.backward => VoiceCue.backward,
      Punch.left => VoiceCue.left,
      Punch.right => VoiceCue.right,
      Punch.pivotLeft => VoiceCue.pivotLeft,
      Punch.pivotRight => VoiceCue.pivotRight,
      Punch.stepIn => VoiceCue.stepIn,
      Punch.stepOut => VoiceCue.stepOut,
      Punch.shuffle => VoiceCue.shuffle,
      Punch.circleLeft => VoiceCue.circleLeft,
      Punch.circleRight => VoiceCue.circleRight,
    };
  }
}
