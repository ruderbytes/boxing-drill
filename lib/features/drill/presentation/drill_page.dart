import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/drill/domain/usecases/start_drill.dart';
import 'package:combo_caller/features/drill/presentation/drill_controller.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DrillPage extends ConsumerWidget {
  const DrillPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drill = ref.watch(drillControllerProvider);
    final settings = ref.watch(settingsProvider).value ?? const DrillSettings();
    final controller = ref.read(drillControllerProvider.notifier);
    final theme = Theme.of(context);

    final clock = drill.phase == DrillPhase.idle
        ? Duration(seconds: settings.roundSeconds)
        : drill.remaining;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(_title(drill), style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              formatClock(clock),
              style: theme.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: _ComboTiles(
                  combo: drill.combo,
                  activeIndex: drill.activeIndex,
                  stance: settings.stance,
                ),
              ),
            ),
            _Controls(
              drill: drill,
              onStart: () => _start(context, controller),
              onPauseResume: drill.paused ? controller.resume : controller.pause,
              onStop: controller.stop,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, DrillController controller) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.start();
    } on NoActiveCombosException {
      messenger.showSnackBar(const SnackBar(content: Text('Aktifkan minimal satu combo.')));
    }
  }

  static String _title(DrillState s) {
    final suffix = s.paused ? ' (dijeda)' : '';
    return switch (s.phase) {
      DrillPhase.idle => 'Siap latihan',
      DrillPhase.work => 'Ronde ${s.round} dari ${s.totalRounds}$suffix',
      DrillPhase.rest => 'Istirahat, berikutnya ronde ${s.round + 1}$suffix',
      DrillPhase.finished => 'Selesai',
    };
  }
}

String formatClock(Duration d) {
  final totalSeconds = (d.inMilliseconds / 1000).ceil();
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '${totalSeconds ~/ 60}:$seconds';
}

class _ComboTiles extends StatelessWidget {
  const _ComboTiles({required this.combo, required this.activeIndex, required this.stance});

  final Combo? combo;
  final int activeIndex;
  final Stance stance;

  @override
  Widget build(BuildContext context) {
    final combo = this.combo;
    if (combo == null) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (i, punch) in combo.punches.indexed)
          _PunchTile(
            code: punch.code,
            label: VoiceCue.of(punch, stance).text,
            active: i == activeIndex,
          ),
      ],
    );
  }
}

class _PunchTile extends StatelessWidget {
  const _PunchTile({required this.code, required this.label, required this.active});

  final String code;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = active ? scheme.onPrimary : scheme.onSurface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      width: 92,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: active ? scheme.primary : Colors.transparent,
        border: Border.all(color: active ? scheme.primary : scheme.outline, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            code,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(label, style: TextStyle(color: foreground), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.drill,
    required this.onStart,
    required this.onPauseResume,
    required this.onStop,
  });

  final DrillState drill;
  final VoidCallback onStart;
  final VoidCallback onPauseResume;
  final VoidCallback onStop;

  static const _size = Size(0, 60);

  @override
  Widget build(BuildContext context) {
    if (!drill.isActive) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onStart,
          style: FilledButton.styleFrom(minimumSize: _size),
          icon: const Icon(Icons.play_arrow),
          label: const Text('MULAI'),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: onPauseResume,
            style: FilledButton.styleFrom(minimumSize: _size),
            icon: Icon(drill.paused ? Icons.play_arrow : Icons.pause),
            label: Text(drill.paused ? 'LANJUT' : 'JEDA'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: onStop,
            style: FilledButton.styleFrom(minimumSize: _size),
            icon: const Icon(Icons.stop),
            label: const Text('BERHENTI'),
          ),
        ),
      ],
    );
  }
}
