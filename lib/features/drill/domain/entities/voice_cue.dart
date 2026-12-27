import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';

/// Kata yang diucapkan pelatih. Hook dan uppercut bergantung pada kuda-kuda.
/// Gerakan tanpa rekaman otomatis memakai TTS.
enum VoiceCue {
  jab('jab', 'jab', 'jab', 'jab', 'ジャブ', 'jab'),
  cross('cross', 'cross', 'cross', 'cross', 'ストレート', 'cross'),
  leftHook('left_hook', 'left hook', 'hook kiri', 'hook izquierdo', '左フック', 'crochet gauche'),
  rightHook('right_hook', 'right hook', 'hook kanan', 'hook derecho', '右フック', 'crochet droit'),
  leftUppercut('left_uppercut', 'left uppercut', 'uppercut kiri', 'uppercut izquierdo', '左アッパー', 'uppercut gauche'),
  rightUppercut('right_uppercut', 'right uppercut', 'uppercut kanan', 'uppercut derecho', '右アッパー', 'uppercut droit'),
  overhand('overhand', 'overhand', 'overhand', 'overhand', 'オーバーハンド', 'overhand'),
  bodyHook('body_hook', 'body hook', 'hook badan', 'gancho al cuerpo', 'ボディフック', 'crochet au corps'),
  bodyCross('body_cross', 'body cross', 'cross badan', 'cross al cuerpo', 'ボディストレート', 'direct au corps'),
  bodyUppercut('body_uppercut', 'body uppercut', 'uppercut badan', 'uppercut al cuerpo', 'ボディライバー', 'uppercut au corps'),
  slip('slip', 'slip', 'slip', 'esquiva', 'スリップ', 'esquive'),
  roll('roll', 'roll', 'roll', 'roll', 'ロール', 'roulement'),
  block('block', 'block', 'blok', 'bloqueo', 'ブロック', 'blocage'),
  parry('parry', 'parry', 'tangkis', 'desvío', 'パリィ', 'parade'),
  catching('catch', 'catch', 'tangkap', 'capturar', 'キャッチ', 'blocage'),
  duck('duck', 'duck', 'tunduk', 'agacharse', 'ダック', 'esquive basse'),
  weave('weave', 'weave', 'weave', 'cabeceo', 'ウィービング', 'esquive rotative'),
  pullBack('pull_back', 'pull back', 'tarik belakang', 'paso atrás', 'バックステップ', 'retrait'),
  shoulderRoll('shoulder_roll', 'shoulder roll', 'shoulder roll', 'shoulder roll', 'ショルダーロール', 'roulement d\'épaule'),
  cover('cover', 'cover', 'cover', 'cobertura', 'カバー', 'couverture'),
  forward('forward', 'forward', 'maju', 'avanzar', '前へ', 'avancer'),
  backward('backward', 'backward', 'mundur', 'atrás', '後ろへ', 'reculer'),
  left('left', 'left', 'kiri', 'izquierda', '左', 'gauche'),
  right('right', 'right', 'kanan', 'derecha', '右', 'droite'),
  pivotLeft('pivot_left', 'pivot left', 'pivot kiri', 'pivote izquierda', '左ピボット', 'pivot gauche'),
  pivotRight('pivot_right', 'pivot right', 'pivot kanan', 'pivote derecha', '右ピボット', 'pivot droit'),
  stepIn('step_in', 'step in', 'langkah masuk', 'paso adelante', 'ステップイン', 'pas en avant'),
  stepOut('step_out', 'step out', 'langkah keluar', 'paso atrás', 'ステップアウト', 'pas en arrière'),
  shuffle('shuffle', 'shuffle', 'shuffle', 'desplazamiento', 'シャッフル', 'chassé'),
  circleLeft('circle_left', 'circle left', 'putar kiri', 'gira izquierda', '左周り', 'cercle gauche'),
  circleRight('circle_right', 'circle right', 'putar kanan', 'gira derecha', '右周り', 'cercle droit');

  const VoiceCue(
    this.file,
    this.textEn,
    this.textId,
    this.textEs,
    this.textJa,
    this.textFr,
  );

  /// Nama berkas rekaman: `assets/audio/voices/<lang>/<file>.mp3`
  final String file;

  /// Teks bahasa Inggris.
  final String textEn;

  /// Teks bahasa Indonesia.
  final String textId;

  /// Teks bahasa Spanyol.
  final String textEs;

  /// Teks bahasa Jepang.
  final String textJa;

  /// Teks bahasa Prancis.
  final String textFr;

  /// Teks berdasarkan bahasa yang dipilih.
  String textFor(VoiceLanguage language) => switch (language) {
        VoiceLanguage.english => textEn,
        VoiceLanguage.indonesian => textId,
        VoiceLanguage.spanish => textEs,
        VoiceLanguage.japanese => textJa,
        VoiceLanguage.french => textFr,
      };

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
