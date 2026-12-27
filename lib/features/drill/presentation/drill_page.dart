import 'dart:math' as math;

import 'package:combo_caller/core/router/app_router.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/drill/domain/usecases/start_drill.dart';
import 'package:combo_caller/features/drill/presentation/drill_controller.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum DrillTab { combo, timer }

/// Palet Drill Screen, mengikuti desain di canvas (boxingdrill.pen).
class _Palette {
  const _Palette({
    required this.primary,
    required this.onPrimary,
    required this.restPrimary,
    required this.bg,
    required this.surface,
    required this.ink,
    required this.inkDim,
    required this.outline,
  });

  final Color primary;
  final Color onPrimary;
  final Color restPrimary;
  final Color bg;
  final Color surface;
  final Color ink;
  final Color inkDim;
  final Color outline;

  static _Palette of(Brightness brightness) => brightness == Brightness.light
      ? const _Palette(
          primary: Color(0xFFD00000),
          onPrimary: Colors.white,
          restPrimary: Color(0xFF16A34A),
          bg: Color(0xFFEEF1F5),
          surface: Colors.white,
          ink: Color(0xFF16202B),
          inkDim: Color(0xFF64748B),
          outline: Color(0xFFD3DAE3),
        )
      : const _Palette(
          primary: Color(0xFFFF4B4B),
          onPrimary: Colors.white,
          restPrimary: Color(0xFF22C55E),
          bg: Color(0xFF0E0F11),
          surface: Color(0xFF1B1E22),
          ink: Color(0xFFF3F4F6),
          inkDim: Color(0xFF9BA1A8),
          outline: Color(0xFF2A2E33),
        );
}

class DrillPage extends ConsumerStatefulWidget {
  const DrillPage({super.key});

  @override
  ConsumerState<DrillPage> createState() => _DrillPageState();
}

class _DrillPageState extends ConsumerState<DrillPage> {
  DrillTab _selectedTab = DrillTab.combo;

  @override
  Widget build(BuildContext context) {
    final drill = ref.watch(drillControllerProvider);
    ref.watch(presetStateProvider);
    final settings = ref.watch(settingsProvider).value ?? const DrillSettings();
    final controller = ref.read(drillControllerProvider.notifier);
    final palette = _Palette.of(Theme.of(context).brightness);

    final currentTab = drill.isActive
        ? (drill.isTimerMode ? DrillTab.timer : DrillTab.combo)
        : _selectedTab;

    final activeSettings = settings.forMode(currentTab == DrillTab.timer);
    final lang = settings.voiceLanguage;

    final phaseSeconds = switch (drill.phase) {
      DrillPhase.prep => activeSettings.prepSeconds,
      DrillPhase.work => activeSettings.roundSeconds,
      DrillPhase.rest => activeSettings.restSeconds,
      _ => 0,
    };
    final remaining = drill.phase == DrillPhase.idle
        ? Duration(seconds: activeSettings.roundSeconds)
        : drill.remaining;

    final combos = ref.watch(comboListProvider).value ?? const <Combo>[];
    final activeCombos = combos.where((c) => c.enabled).toList();
    final avgPunches = activeCombos.isEmpty
        ? 0.0
        : activeCombos.map((c) => c.punches.length).reduce((a, b) => a + b) /
            activeCombos.length;
    final punchesEstimate = (drill.totalRounds * avgPunches).round();
    final streak = streakDays(ref.watch(dailyStatsProvider));
    final elapsedFraction = phaseSeconds <= 0
        ? 0.0
        : (phaseSeconds - remaining.inMilliseconds / 1000).clamp(0.0, phaseSeconds) /
            phaseSeconds;

    final totalDrillSeconds = (activeSettings.rounds * activeSettings.roundSeconds) +
        ((activeSettings.rounds > 1 ? activeSettings.rounds - 1 : 0) * activeSettings.restSeconds) +
        activeSettings.prepSeconds;
    final totalDurationText = formatTotalTime(totalDrillSeconds);

    final presetState = ref.watch(presetStateProvider).value;
    String activeChipName = 'Custom';
    if (presetState != null) {
      if (presetState.activePresetId == 'quick-setup') {
        activeChipName = 'Quick Setup';
      } else if (presetState.activePresetId == 'custom') {
        activeChipName = 'Custom';
      } else {
        final activeP = presetState.activePreset;
        if (activeP != null) {
          activeChipName = activeP.nameFor(lang);
        }
      }
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Title
            if (drill.phase != DrillPhase.finished) ...[
              Text(
                currentTab == DrillTab.timer
                    ? (drill.isActive
                        ? _title(drill, lang)
                        : tr(lang, en: 'Timer Drill', id: 'Latihan Timer', es: 'Temporizador', ja: 'タイマー ドリル', fr: 'Minuteur'))
                    : _title(drill, lang),
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Switcher Tab Combo / Timer
            if (!drill.isActive && drill.phase != DrillPhase.finished) ...[
              _TabSwitcher(
                selected: currentTab,
                onChanged: (tab) => setState(() => _selectedTab = tab),
                palette: palette,
              ),
              const SizedBox(height: 20),
            ],

            // Content berdasarkan Tab
            if (currentTab == DrillTab.timer) ...[
              if (drill.isActive && !drill.paused)
                _RoundProgress(
                  currentRound: drill.round,
                  totalRounds: drill.totalRounds,
                  palette: palette,
                  isRest: drill.phase == DrillPhase.rest,
                ),
              Expanded(
                child: switch (drill.phase) {
                  DrillPhase.finished => _FinishedSummary(
                      rounds: drill.totalRounds,
                      durationText: totalDurationText,
                      punches: punchesEstimate,
                      streak: streak,
                      lang: lang,
                      palette: palette,
                    ),
                  DrillPhase.idle => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formatClock(remaining),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 96,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(lang, en: 'per round', id: 'per ronde', es: 'por ronda', ja: 'ラウンド毎', fr: 'par round'),
                          style: TextStyle(
                            color: palette.inkDim,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(lang, en: 'Total time $totalDurationText', id: 'Total waktu $totalDurationText', es: 'Tiempo total $totalDurationText', ja: '合計時間 $totalDurationText', fr: 'Temps total $totalDurationText'),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  _ => Center(
                      child: _TimerCircleOnly(
                        progress: elapsedFraction,
                        palette: palette,
                        timerText: formatClock(remaining),
                        roundText: drill.phase == DrillPhase.prep
                            ? tr(lang, en: 'Get Ready', id: 'Persiapan', es: 'Prepárate', ja: '準備', fr: 'Préparez-vous')
                            : drill.phase == DrillPhase.rest
                                ? tr(lang, en: 'REST', id: 'Istirahat', es: 'DESCANSO', ja: '休憩', fr: 'REPOS')
                                : tr(lang, en: 'Round ${drill.round}', id: 'Ronde ${drill.round}', es: 'Ronda ${drill.round}', ja: 'ラウンド ${drill.round}', fr: 'Round ${drill.round}'),
                        isRest: drill.phase == DrillPhase.rest,
                      ),
                    ),
                },
              ),
              _TimerControls(
                drill: drill,
                lang: lang,
                palette: palette,
                onStart: () => _startTimer(context, controller),
                onPauseResume: drill.paused ? controller.resume : controller.pause,
                onStop: controller.stop,
                onShowStats: () => context.push(AppRoutes.stats),
              ),
            ] else ...[
              if (drill.isActive && !drill.paused)
                _RoundProgress(
                  currentRound: drill.round,
                  totalRounds: drill.totalRounds,
                  palette: palette,
                  isRest: drill.phase == DrillPhase.rest,
                ),
              Expanded(
                child: switch (drill.phase) {
                  DrillPhase.finished => _FinishedSummary(
                      rounds: drill.totalRounds,
                      durationText: totalDurationText,
                      punches: punchesEstimate,
                      streak: streak,
                      lang: lang,
                      palette: palette,
                    ),
                  DrillPhase.idle => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formatClock(remaining),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 96,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(lang, en: 'per round', id: 'per ronde', es: 'por ronda', ja: 'ラウンド毎', fr: 'par round'),
                          style: TextStyle(
                            color: palette.inkDim,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(lang, en: 'Total time $totalDurationText', id: 'Total waktu $totalDurationText', es: 'Tiempo total $totalDurationText', ja: '合計時間 $totalDurationText', fr: 'Temps total $totalDurationText'),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  _ => Center(
                      child: _TimerRing(
                        progress: elapsedFraction,
                        label: _ringLabel(drill, lang),
                        code: _ringCode(drill),
                        name: _ringName(drill, settings),
                        step: drill.activeIndex + 1,
                        total: drill.combo?.punches.length ?? 0,
                        palette: palette,
                        timerText: formatClock(remaining),
                        isRest: drill.phase == DrillPhase.rest,
                      ),
                    ),
                },
              ),
              if (!drill.isActive && drill.phase == DrillPhase.idle) ...[
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          ref.read(drillModeProvider.notifier).setMode(DrillMode.combo);
                          context.go(AppRoutes.settings);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.outline.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tr(lang, en: 'Time & Rhythm', id: 'Waktu & Ritme', es: 'Tiempo y Ritmo', ja: '時間とリズム', fr: 'Temps et Rythme'),
                                    style: TextStyle(
                                      color: palette.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.chevron_right_rounded, size: 16, color: palette.primary),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tr(lang, en: '$activeChipName · ${activeSettings.rounds} rounds', id: '$activeChipName · ${activeSettings.rounds} ronde', es: '$activeChipName · ${activeSettings.rounds} rondas', ja: '$activeChipName · ${activeSettings.rounds} ラウンド', fr: '$activeChipName · ${activeSettings.rounds} rounds'),
                                style: TextStyle(
                                  color: palette.inkDim,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => context.go(AppRoutes.combos),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.outline.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tr(lang, en: 'Combos', id: 'Combo', es: 'Combos', ja: 'コンボ', fr: 'Combos'),
                                    style: TextStyle(
                                      color: palette.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.chevron_right_rounded, size: 16, color: palette.primary),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeCombos.isEmpty
                                    ? tr(lang, en: 'None active', id: 'Belum aktif', es: 'Ninguno activo', ja: 'アクティブなし', fr: 'Aucun actif')
                                    : tr(lang, en: '${activeCombos.length} active', id: '${activeCombos.length} aktif', es: '${activeCombos.length} activos', ja: '${activeCombos.length} アクティブ', fr: '${activeCombos.length} actifs'),
                                style: TextStyle(
                                  color: palette.inkDim,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              _Controls(
                drill: drill,
                lang: lang,
                palette: palette,
                onStart: () => _startCombo(context, controller, lang),
                onPauseResume: drill.paused ? controller.resume : controller.pause,
                onStop: controller.stop,
                onShowStats: () => context.push(AppRoutes.stats),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _startCombo(BuildContext context, DrillController controller, VoiceLanguage lang) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.start(isTimerMode: false);
    } on NoActiveCombosException {
      messenger.showSnackBar(SnackBar(
        content: Text(
          tr(lang, en: 'Enable at least one combo.', id: 'Aktifkan minimal satu combo.', es: 'Activa al menos un combo.', ja: '少なくとも1つのコンボを有効にしてください。', fr: 'Activez au moins un combo.'),
        ),
      ));
    }
  }

  Future<void> _startTimer(BuildContext context, DrillController controller) async {
    await controller.start(isTimerMode: true);
  }

  static String _title(DrillState s, VoiceLanguage lang) {
    final suffix = s.paused ? tr(lang, en: ' (paused)', id: ' (dijeda)', es: ' (pausado)', ja: ' (一時停止)', fr: ' (en pause)') : '';
    return switch (s.phase) {
      DrillPhase.idle => tr(lang, en: 'Ready for drill', id: 'Siap latihan', es: 'Listo para entrenar', ja: 'ドリル準備完了', fr: 'Prêt pour l\'entraînement'),
      DrillPhase.prep => tr(lang, en: 'Get Ready$suffix', id: 'Persiapan$suffix', es: 'Prepárate$suffix', ja: '準備してください$suffix', fr: 'Préparez-vous$suffix'),
      DrillPhase.work => tr(lang, en: 'Round ${s.round} of ${s.totalRounds}$suffix', id: 'Ronde ${s.round} dari ${s.totalRounds}$suffix', es: 'Ronda ${s.round} de ${s.totalRounds}$suffix', ja: 'ラウンド ${s.round} / ${s.totalRounds}$suffix', fr: 'Round ${s.round} sur ${s.totalRounds}$suffix'),
      DrillPhase.rest => tr(lang, en: 'Rest, next round ${s.round + 1}$suffix', id: 'Istirahat, berikutnya ronde ${s.round + 1}$suffix', es: 'Descanso, siguiente ronda ${s.round + 1}$suffix', ja: '休憩、次のラウンド ${s.round + 1}$suffix', fr: 'Repos, prochain round ${s.round + 1}$suffix'),
      DrillPhase.finished => tr(lang, en: 'Finished', id: 'Selesai', es: 'Finalizado', ja: '完了', fr: 'Terminé'),
    };
  }

  static String _ringLabel(DrillState s, VoiceLanguage lang) {
    if (s.paused) return tr(lang, en: 'PAUSED', id: 'DIJEDA', es: 'EN PAUSA', ja: '一時停止', fr: 'EN PAUSE');
    if (s.phase == DrillPhase.prep) return tr(lang, en: 'GET READY', id: 'PERSIAPAN', es: 'PREPÁRATE', ja: '準備', fr: 'PRÉPAREZ-VOUS');
    if (s.phase == DrillPhase.rest) return tr(lang, en: 'NEXT COMBO', id: 'COMBO BERIKUTNYA', es: 'SIGUIENTE COMBO', ja: '次のコンボ', fr: 'PROCHAIN COMBO');
    return tr(
      lang,
      en: 'PUNCH ${s.activeIndex + 1} OF ${s.combo?.punches.length ?? 0}',
      id: 'PUKULAN ${s.activeIndex + 1} DARI ${s.combo?.punches.length ?? 0}',
      es: 'GOLPE ${s.activeIndex + 1} DE ${s.combo?.punches.length ?? 0}',
      ja: 'パンチ ${s.activeIndex + 1} / ${s.combo?.punches.length ?? 0}',
      fr: 'COUP ${s.activeIndex + 1} SUR ${s.combo?.punches.length ?? 0}',
    );
  }

  static String _ringCode(DrillState s) {
    if (s.phase == DrillPhase.prep) return formatClock(s.remaining);
    if (s.phase == DrillPhase.rest) return 'REST';
    final combo = s.combo;
    if (combo == null) return '';
    final index = s.activeIndex.clamp(0, combo.punches.length - 1);
    return combo.punches[index].code;
  }

  static String _ringName(DrillState s, DrillSettings settings) {
    final lang = settings.voiceLanguage;
    if (s.phase == DrillPhase.prep) {
      return tr(lang, en: 'Get into position', id: 'Siapkan posisi kuda-kuda', es: 'Ponte en posición', ja: '構えてください', fr: 'Mettez-vous en position');
    }
    final combo = s.combo;
    if (combo == null) return '';
    final cues = combo.punches.map((p) => VoiceCue.of(p, settings.stance).textFor(lang)).join(' · ');
    if (s.phase == DrillPhase.rest) {
      return '${combo.label} · $cues';
    }
    final index = s.activeIndex.clamp(0, combo.punches.length - 1);
    return VoiceCue.of(combo.punches[index], settings.stance).textFor(lang);
  }
}

class _TabSwitcher extends StatelessWidget {
  const _TabSwitcher({
    required this.selected,
    required this.onChanged,
    required this.palette,
  });

  final DrillTab selected;
  final ValueChanged<DrillTab> onChanged;
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.outline.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(DrillTab.combo),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: selected == DrillTab.combo ? palette.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Combo',
                  style: TextStyle(
                    color: selected == DrillTab.combo ? palette.onPrimary : palette.inkDim,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(DrillTab.timer),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: selected == DrillTab.timer ? palette.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Timer',
                  style: TextStyle(
                    color: selected == DrillTab.timer ? palette.onPrimary : palette.inkDim,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String formatClock(Duration d) {
  final totalSeconds = (d.inMilliseconds / 1000).ceil();
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '${totalSeconds ~/ 60}:$seconds';
}

String formatTotalTime(int totalSeconds) {
  final duration = Duration(seconds: totalSeconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class _FinishedSummary extends StatelessWidget {
  const _FinishedSummary({
    required this.rounds,
    required this.durationText,
    required this.punches,
    required this.streak,
    required this.lang,
    required this.palette,
  });

  final int rounds;
  final String durationText;
  final int punches;
  final int streak;
  final VoiceLanguage lang;
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    final labelDuration = tr(lang, en: 'Duration', id: 'Durasi', es: 'Duración', ja: '時間', fr: 'Durée');
    final labelRounds = tr(lang, en: 'Rounds', id: 'Ronde', es: 'Rondas', ja: 'ラウンド', fr: 'Rounds');
    final labelPunches = tr(lang, en: 'Punches', id: 'Pukulan', es: 'Golpes', ja: 'パンチ数', fr: 'Coups');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Center(
          child: SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.primary, width: 5),
                  ),
                ),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.primary.withValues(alpha: 0.15),
                  ),
                  child: Icon(Icons.check, size: 52, color: palette.primary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr(lang, en: 'Finished!', id: 'Selesai!', es: '¡Finalizado!', ja: '完了！', fr: 'Terminé !'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.ink,
            fontSize: 40,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            lang,
            en: 'You completed $rounds rounds of workout today.\nGreat job, keep the rhythm!',
            id: 'Kamu menyelesaikan $rounds ronde latihan hari ini.\nBagus, pertahankan ritmenya!',
            es: 'Completaste $rounds rondas de entrenamiento hoy.\n¡Buen trabajo, mantén el ritmo!',
            ja: '本日は $rounds ラウンドのワークアウトを完了しました。\n素晴らしい！その調子で！',
            fr: 'Vous avez terminé $rounds rounds d\'entraînement aujourd\'hui.\nBeau travail, gardez le rythme !',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.inkDim, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(lang, en: 'Session Summary', id: 'Ringkasan Sesi', es: 'Resumen de Sesión', ja: 'セッション概要', fr: 'Résumé de la Session'),
                style: TextStyle(color: palette.ink, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (value, label) in [
                    (durationText, labelDuration),
                    ('$rounds', labelRounds),
                    ('$punches', labelPunches),
                  ]) ...[
                    Expanded(
                      child: Container(
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.bg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              value,
                              style: TextStyle(
                                color: palette.primary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              label,
                              style: TextStyle(color: palette.inkDim, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (label != labelPunches) const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: palette.bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.local_fire_department, color: palette.primary, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      streak > 0
                          ? tr(
                              lang,
                              en: '$streak-day workout streak — keep it up!',
                              id: 'Streak latihan $streak hari — pertahankan!',
                              es: '¡Racha de $streak días — sigue así!',
                              ja: '$streak日連続ワークアウト達成！その調子！',
                              fr: 'Série de $streak jours — continuez !',
                            )
                          : tr(
                              lang,
                              en: 'Complete a workout today to start a streak!',
                              id: 'Selesaikan latihan hari ini untuk mulai streak!',
                              es: '¡Completa un entrenamiento hoy para iniciar una racha!',
                              ja: '本日ワークアウトを完了して連続記録をスタート！',
                              fr: 'Terminez un entraînement aujourd\'hui pour démarrer une série !',
                            ),
                      style: TextStyle(color: palette.ink, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundProgress extends StatelessWidget {
  const _RoundProgress({
    required this.currentRound,
    required this.totalRounds,
    required this.palette,
    this.isRest = false,
  });

  final int currentRound;
  final int totalRounds;
  final _Palette palette;
  final bool isRest;

  @override
  Widget build(BuildContext context) {
    final count = totalRounds <= 0 ? 1 : totalRounds;
    final activeColor = isRest ? palette.restPrimary : palette.primary;

    return Row(
      children: [
        for (var i = 1; i <= count; i++) ...[
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: i <= currentRound ? activeColor : palette.outline,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          if (i < count) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _TimerCircleOnly extends StatelessWidget {
  const _TimerCircleOnly({
    required this.progress,
    required this.palette,
    required this.timerText,
    required this.roundText,
    this.isRest = false,
  });

  final double progress;
  final _Palette palette;
  final String timerText;
  final String roundText;
  final bool isRest;

  @override
  Widget build(BuildContext context) {
    final activeColor = isRest ? palette.restPrimary : palette.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 280,
          height: 280,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: progress,
                    track: palette.outline,
                    arc: activeColor,
                  ),
                ),
              ),
              Container(
                width: 256,
                height: 256,
                decoration: BoxDecoration(
                  color: palette.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    roundText,
                    style: TextStyle(
                      color: activeColor == palette.restPrimary ? activeColor : palette.ink,
                      fontSize: 50,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          timerText,
          style: TextStyle(
            color: activeColor == palette.restPrimary ? activeColor : palette.ink,
            fontSize: 60,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.progress,
    required this.label,
    required this.code,
    required this.name,
    required this.step,
    required this.total,
    required this.palette,
    required this.timerText,
    this.isRest = false,
  });

  final double progress;
  final String label;
  final String code;
  final String name;
  final int step;
  final int total;
  final _Palette palette;
  final String timerText;
  final bool isRest;

  @override
  Widget build(BuildContext context) {
    final activeColor = isRest ? palette.restPrimary : palette.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 280,
          height: 280,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: progress,
                    track: palette.outline,
                    arc: activeColor,
                  ),
                ),
              ),
              Container(
                width: 256,
                height: 256,
                decoration: BoxDecoration(
                  color: palette.surface,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: activeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        code,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: code.length <= 2 ? 96 : 52,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: TextStyle(color: palette.inkDim, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    if (total > 0 && step > 0) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 1; i <= total; i++)
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i <= step ? 10 : 8,
                              height: i <= step ? 10 : 8,
                              decoration: BoxDecoration(
                                color: i <= step ? palette.primary : palette.outline,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          timerText,
          style: TextStyle(
            color: palette.ink,
            fontSize: 60,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.track, required this.arc});

  final double progress;
  final Color track;
  final Color arc;

  static const _strokeWidth = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    final radius = size.shortestSide / 2 - _strokeWidth / 2;
    final center = Offset(size.width / 2, size.height / 2);

    stroke.color = track;
    canvas.drawCircle(center, radius, stroke);

    stroke.color = arc;
    stroke.strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.arc != arc || oldDelegate.track != track;
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.drill,
    required this.lang,
    required this.palette,
    required this.onStart,
    required this.onPauseResume,
    required this.onStop,
    required this.onShowStats,
  });

  final DrillState drill;
  final VoiceLanguage lang;
  final _Palette palette;
  final VoidCallback onStart;
  final VoidCallback onPauseResume;
  final VoidCallback onStop;
  final VoidCallback onShowStats;

  static const _size = Size(0, 56);
  static const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(999)));

  @override
  Widget build(BuildContext context) {
    if (drill.phase == DrillPhase.finished) {
      return Column(
        children: [
          _pill(
            context,
            onPressed: onStart,
            background: palette.primary,
            foreground: palette.onPrimary,
            icon: Icons.refresh,
            label: tr(lang, en: 'DRILL AGAIN', id: 'LATIHAN LAGI', es: 'ENTRENAR OTRA VEZ', ja: '再ドリル', fr: 'RE-ENTRAÎNER'),
          ),
          const SizedBox(height: 10),
          _pill(
            context,
            onPressed: onShowStats,
            background: palette.surface,
            foreground: palette.ink,
            icon: Icons.bar_chart,
            label: tr(lang, en: 'VIEW STATS', id: 'LIHAT STATISTIK', es: 'VER ESTADÍSTICAS', ja: '統計を見る', fr: 'VOIR STATS'),
          ),
        ],
      );
    }
    if (!drill.isActive) {
      return _pill(
        context,
        onPressed: onStart,
        background: palette.primary,
        foreground: palette.onPrimary,
        icon: Icons.play_arrow,
        label: tr(lang, en: 'START', id: 'MULAI', es: 'INICIAR', ja: 'スタート', fr: 'DÉMARRER'),
      );
    }
    return Row(
      children: [
        Expanded(
          child: _pill(
            context,
            onPressed: onPauseResume,
            background: palette.surface,
            foreground: palette.ink,
            icon: drill.paused ? Icons.play_arrow : Icons.pause,
            label: drill.paused
                ? tr(lang, en: 'RESUME', id: 'LANJUT', es: 'REANUDAR', ja: '再開', fr: 'REPRENDRE')
                : tr(lang, en: 'PAUSE', id: 'JEDA', es: 'PAUSA', ja: '一時停止', fr: 'PAUSE'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _pill(
            context,
            onPressed: onStop,
            background: palette.primary,
            foreground: palette.onPrimary,
            icon: Icons.stop,
            label: tr(lang, en: 'STOP', id: 'BERHENTI', es: 'DETENER', ja: 'ストップ', fr: 'ARRÊTER'),
          ),
        ),
      ],
    );
  }

  Widget _pill(
    BuildContext context, {
    required VoidCallback onPressed,
    required Color background,
    required Color foreground,
    required IconData icon,
    required String label,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: _size,
        shape: _shape,
        backgroundColor: background,
        foregroundColor: foreground,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
      ),
      icon: Icon(icon, size: 22),
      label: Text(label),
    );
  }
}

class _TimerControls extends StatelessWidget {
  const _TimerControls({
    required this.drill,
    required this.lang,
    required this.palette,
    required this.onStart,
    required this.onPauseResume,
    required this.onStop,
    required this.onShowStats,
  });

  final DrillState drill;
  final VoiceLanguage lang;
  final _Palette palette;
  final VoidCallback onStart;
  final VoidCallback onPauseResume;
  final VoidCallback onStop;
  final VoidCallback onShowStats;

  static const _size = Size(0, 56);
  static const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(999)));

  @override
  Widget build(BuildContext context) {
    if (drill.phase == DrillPhase.finished) {
      return Column(
        children: [
          _pill(
            context,
            onPressed: onStart,
            background: palette.primary,
            foreground: palette.onPrimary,
            icon: Icons.refresh,
            label: tr(lang, en: 'START', id: 'MULAI', es: 'INICIAR', ja: 'スタート', fr: 'DÉMARRER'),
          ),
          const SizedBox(height: 10),
          _pill(
            context,
            onPressed: onShowStats,
            background: palette.surface,
            foreground: palette.ink,
            icon: Icons.bar_chart,
            label: tr(lang, en: 'VIEW STATS', id: 'LIHAT STATISTIK', es: 'VER ESTADÍSTICAS', ja: '統計を見る', fr: 'VOIR STATS'),
          ),
        ],
      );
    }
    if (!drill.isActive) {
      return _pill(
        context,
        onPressed: onStart,
        background: palette.primary,
        foreground: palette.onPrimary,
        icon: Icons.play_arrow,
        label: tr(lang, en: 'START', id: 'MULAI', es: 'INICIAR', ja: 'スタート', fr: 'DÉMARRER'),
      );
    }
    return Row(
      children: [
        Expanded(
          child: _pill(
            context,
            onPressed: onPauseResume,
            background: palette.surface,
            foreground: palette.ink,
            icon: drill.paused ? Icons.play_arrow : Icons.pause,
            label: drill.paused
                ? tr(lang, en: 'RESUME', id: 'LANJUT', es: 'REANUDAR', ja: '再開', fr: 'REPRENDRE')
                : tr(lang, en: 'PAUSE', id: 'JEDA', es: 'PAUSA', ja: '一時停止', fr: 'PAUSE'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _pill(
            context,
            onPressed: onStop,
            background: palette.primary,
            foreground: palette.onPrimary,
            icon: Icons.stop,
            label: tr(lang, en: 'STOP', id: 'BERHENTI', es: 'DETENER', ja: 'ストップ', fr: 'ARRÊTER'),
          ),
        ),
      ],
    );
  }

  Widget _pill(
    BuildContext context, {
    required VoidCallback onPressed,
    required Color background,
    required Color foreground,
    required IconData icon,
    required String label,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: _size,
        shape: _shape,
        backgroundColor: background,
        foregroundColor: foreground,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
      ),
      icon: Icon(icon, size: 22),
      label: Text(label),
    );
  }
}
