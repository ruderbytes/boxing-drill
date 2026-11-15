import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';

/// Kata yang diucapkan pelatih. Hook dan uppercut bergantung pada kuda-kuda.
/// Gerakan tanpa rekaman otomatis memakai TTS.
enum VoiceCue {
  jab('jab', 'jab', 'jab'),
  cross('cross', 'cross', 'cross'),
  leftHook('left_hook', 'left hook', 'hook kiri'),
  rightHook('right_hook', 'right hook', 'hook kanan'),
  leftUppercut('left_uppercut', 'left uppercut', 'uppercut kiri'),
  rightUppercut('right_uppercut', 'right uppercut', 'uppercut kanan'),
  overhand('overhand', 'overhand', 'overhand'),
  bodyHook('body_hook', 'body hook', 'hook badan'),
  bodyCross('body_cross', 'body cross', 'cross badan'),
  bodyUppercut('body_uppercut', 'body uppercut', 'uppercut badan'),
  slip('slip', 'slip', 'slip'),
  roll('roll', 'roll', 'roll'),
  block('block', 'block', 'blok'),
  parry('parry', 'parry', 'tangkis'),
  catching('catch', 'catch', 'tangkap'),
  duck('duck', 'duck', 'tunduk'),
  weave('weave', 'weave', 'weave'),
  pullBack('pull_back', 'pull back', 'tarik belakang'),
  shoulderRoll('shoulder_roll', 'shoulder roll', 'shoulder roll'),
  cover('cover', 'cover', 'cover'),
  forward('forward', 'forward', 'maju'),
  backward('backward', 'backward', 'mundur'),
  left('left', 'left', 'kiri'),
  right('right', 'right', 'kanan'),
  pivotLeft('pivot_left', 'pivot left', 'pivot kiri'),
  pivotRight('pivot_right', 'pivot right', 'pivot kanan'),
  stepIn('step_in', 'step in', 'langkah masuk'),
  stepOut('step_out', 'step out', 'langkah keluar'),
  shuffle('shuffle', 'shuffle', 'shuffle'),
  circleLeft('circle_left', 'circle left', 'putar kiri'),
  circleRight('circle_right', 'circle right', 'putar kanan');

  const VoiceCue(this.file, this.textEn, this.textId);

  /// Nama berkas rekaman: `assets/audio/voices/<lang>/<file>.mp3`
  final String file;

  /// Teks bahasa Inggris.
  final String textEn;

  /// Teks bahasa Indonesia.
  final String textId;

  /// Teks berdasarkan bahasa yang dipilih.
  String textFor(VoiceLanguage language) =>
      language == VoiceLanguage.indonesian ? textId : textEn;

  /// Default text (bahasa Inggris).
  String get text => textEn;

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
