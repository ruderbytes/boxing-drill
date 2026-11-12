import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('orthodox lead hook is a left hook', () {
    expect(VoiceCue.of(Punch.leadHook, Stance.orthodox), VoiceCue.leftHook);
  });

  test('southpaw swaps hooks and uppercuts', () {
    expect(VoiceCue.of(Punch.leadHook, Stance.southpaw), VoiceCue.rightHook);
    expect(VoiceCue.of(Punch.rearUppercut, Stance.southpaw), VoiceCue.leftUppercut);
  });

  test('jab and cross do not depend on stance', () {
    expect(VoiceCue.of(Punch.jab, Stance.southpaw), VoiceCue.jab);
    expect(VoiceCue.of(Punch.cross, Stance.southpaw), VoiceCue.cross);
  });
}
