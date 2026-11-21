import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/drill/domain/drill_engine.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeVoice implements VoiceCoach {
  final cues = <VoiceCue>[];
  final announcedRounds = <int>[];
  var finished = false;

  @override
  Future<void> prepare(VoiceLanguage language) async {}

  @override
  Future<void> speak(VoiceCue cue, {required double rate}) async {
    cues.add(cue);
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  @override
  Future<void> announceRound(int round) async => announcedRounds.add(round);

  @override
  Future<void> announceFinish() async => finished = true;

  @override
  Future<void> stop() async {}
}

class FakeBell implements BellPlayer {
  var rings = 0;

  @override
  Future<void> ring() async => rings++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final combos = [
    const Combo(id: 'a', punches: [Punch.jab, Punch.cross]),
  ];
  const settings = DrillSettings(
    rounds: 2,
    roundSeconds: 1,
    restSeconds: 0,
    comboPauseSeconds: 0.1,
    punchGapSeconds: 0.05,
    shuffle: false,
  );

  test('runs all rounds, rings the bell and finishes', () async {
    final voice = FakeVoice();
    final bell = FakeBell();
    final engine = DrillEngine(voice: voice, bell: bell);

    await engine.start(DrillConfig(settings: settings, combos: combos));

    expect(engine.state.phase, DrillPhase.finished);
    expect(voice.announcedRounds, [1, 2]);
    expect(voice.finished, isTrue);
    expect(bell.rings, 4); // awal + akhir untuk tiap ronde
    expect(voice.cues.take(2), [VoiceCue.jab, VoiceCue.cross]);
    await engine.dispose();
  });

  test('stop ends the drill and returns to idle', () async {
    final voice = FakeVoice();
    final engine = DrillEngine(voice: voice, bell: FakeBell());

    final run = engine.start(DrillConfig(settings: settings, combos: combos));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    engine.stop();
    await run;

    expect(engine.state.phase, DrillPhase.idle);
    expect(voice.finished, isFalse);
    await engine.dispose();
  });

  test('pause freezes the clock and resume continues', () async {
    final engine = DrillEngine(voice: FakeVoice(), bell: FakeBell());
    final run = engine.start(DrillConfig(settings: settings, combos: combos));

    await Future<void>.delayed(const Duration(milliseconds: 250));
    engine.pause();
    final frozen = engine.state.remaining;
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(engine.state.paused, isTrue);
    expect(engine.state.remaining, frozen);

    engine.resume();
    engine.stop();
    await run;
    await engine.dispose();
  });
}
