import 'dart:async';

import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/ports/drill_ports.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final drillControllerProvider =
    NotifierProvider<DrillController, DrillState>(DrillController.new);

class DrillController extends Notifier<DrillState> {
  (DrillPhase, int, bool)? _lastPublished;

  @override
  DrillState build() {
    final engine = ref.watch(drillEngineProvider);
    final session = ref.watch(backgroundSessionProvider);

    final subscriptions = <StreamSubscription<Object>>[
      engine.states.listen(_onState),
      session.commands.listen(_onCommand),
    ];
    ref.onDispose(() {
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    });
    return engine.state;
  }

  /// Melempar [NoActiveCombosException] bila tidak ada combo aktif (pada mode combo).
  Future<void> start({bool isTimerMode = false}) =>
      ref.read(startDrillProvider).call(isTimerMode: isTimerMode);

  void pause() => ref.read(drillEngineProvider).pause();
  void resume() => ref.read(drillEngineProvider).resume();
  void stop() => ref.read(drillEngineProvider).stop();

  void _onState(DrillState next) {
    state = next;
    if (!next.isActive) {
      _lastPublished = null;
      return;
    }
    // Perbarui notifikasi hanya saat fase/ronde/jeda berubah, bukan tiap tick.
    final key = (next.phase, next.round, next.paused);
    if (key == _lastPublished) return;
    _lastPublished = key;

    unawaited(
      ref.read(backgroundSessionProvider).publish(
            title: 'Ronde ${next.round} dari ${next.totalRounds}',
            subtitle: next.paused
                ? 'Dijeda'
                : next.phase == DrillPhase.prep
                    ? 'Persiapan'
                    : next.phase == DrillPhase.work
                        ? 'Latihan'
                        : 'Istirahat',
            playing: !next.paused,
          ),
    );
  }

  void _onCommand(SessionCommand command) {
    switch (command) {
      case SessionCommand.play:
        resume();
      case SessionCommand.pause:
        pause();
      case SessionCommand.stop:
        stop();
    }
  }
}
