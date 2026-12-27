import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dashboard statistik latihan: ringkasan ronde, heatmap 12 minggu,
/// dan bar chart 7 hari (mengikuti desain canvas).
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stats = ref.watch(dailyStatsProvider);
    final settings = ref.watch(settingsProvider).value;
    final notifier = ref.read(dailyStatsProvider.notifier);
    final lang = settings?.voiceLanguage ?? VoiceLanguage.english;

    final week = notifier.lastDays(7);
    final weekTotals = totalsFor(week);
    final activeDaysThisWeek = week.where((e) => e.$2.sessions > 0).length;
    final targetRoundsPerSession = settings?.rounds ?? 5;
    final targetRoundsWeek = targetRoundsPerSession * 5;
    final targetMinutesWeek = (targetRoundsWeek * (settings?.roundSeconds ?? 180)) ~/ 60;
    final targetPct = targetRoundsWeek <= 0
        ? 0
        : (weekTotals.rounds * 100 ~/ targetRoundsWeek).clamp(0, 100);
    final avgMinutes = weekTotals.sessions == 0
        ? 0
        : weekTotals.seconds ~/ weekTotals.sessions ~/ 60;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(lang, en: 'Statistics', id: 'Statistik', es: 'Estadísticas', ja: '統計', fr: 'Statistiques'), style: theme.textTheme.headlineMedium),
                    Text(
                      _formatDate(DateTime.now(), lang),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr(lang, en: 'Calendar & Streaks', id: 'Kalender & Streaks', es: 'Calendario y Rachas', ja: 'カレンダー＆ストリーク', fr: 'Calendrier & Séries'),
                onPressed: () => _showCalendarSheet(context, ref, lang),
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.sports_mma,
            title: tr(lang, en: 'Workout Rounds', id: 'Ronde Latihan', es: 'Rondas de Entrenamiento', ja: 'ワークアウト ラウンド', fr: 'Rounds d\'Entraînement'),
            subtitle: tr(
              lang,
              en: 'Goal: $targetRoundsWeek rounds | $activeDaysThisWeek days active this week',
              id: 'Target: $targetRoundsWeek ronde | $activeDaysThisWeek hari aktif pekan ini',
              es: 'Meta: $targetRoundsWeek rondas | $activeDaysThisWeek días activos esta semana',
              ja: '目標: $targetRoundsWeek ラウンド | 今週アクティブ $activeDaysThisWeek 日',
              fr: 'Objectif : $targetRoundsWeek rounds | $activeDaysThisWeek jours actifs cette semaine',
            ),
            pills: [
              ('${weekTotals.rounds}', tr(lang, en: 'Completed', id: 'Ronde selesai', es: 'Completado', ja: '完了', fr: 'Terminé')),
              ('$targetPct%', tr(lang, en: 'Target', id: 'Target', es: 'Meta', ja: '目標', fr: 'Objectif')),
              ('${weekTotals.punches}', tr(lang, en: 'Punches', id: 'Pukulan', es: 'Golpes', ja: 'パンチ数', fr: 'Coups')),
            ],
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _Heatmap(
                stats: stats,
                scheme: scheme,
                language: lang,
                goalRounds: settings?.rounds ?? 5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.timer_outlined,
            title: tr(lang, en: 'Workout Time', id: 'Waktu Latihan', es: 'Tiempo de Entrenamiento', ja: 'ワークアウト時間', fr: 'Temps d\'Entraînement'),
            subtitle: tr(
              lang,
              en: 'Goal: 5 sessions | $targetMinutesWeek min this week',
              id: 'Target: 5 sesi | $targetMinutesWeek menit pekan ini',
              es: 'Meta: 5 sesiones | $targetMinutesWeek min esta semana',
              ja: '目標: 5セッション | 今週 $targetMinutesWeek 分',
              fr: 'Objectif : 5 sessions | $targetMinutesWeek min cette semaine',
            ),
            pills: [
              ('${weekTotals.sessions}', tr(lang, en: 'Sessions', id: 'Sesi pekan ini', es: 'Sesiones', ja: 'セッション数', fr: 'Sessions')),
              ('${weekTotals.seconds ~/ 60}m', tr(lang, en: 'Total', id: 'Total pekan ini', es: 'Total', ja: '合計', fr: 'Total')),
              ('$avgMinutes ${tr(lang, en: 'min', id: 'mnt', es: 'min', ja: '分', fr: 'min')}', tr(lang, en: 'Avg session', id: 'Rata-rata sesi', es: 'Promed. sesión', ja: '平均セッション', fr: 'Session moy.')),
            ],
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _WeeklyBars(week: week, scheme: scheme, language: lang),
            ),
          ),
        ],
      ),
    );
  }

  void _showCalendarSheet(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CalendarModalSheet(
        initialMonth: DateTime.now(),
        lang: lang,
      ),
    );
  }

  static String _formatDate(DateTime d, VoiceLanguage lang) {
    final days = switch (lang) {
      VoiceLanguage.english => const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
      VoiceLanguage.indonesian => const ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'],
      VoiceLanguage.spanish => const ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'],
      VoiceLanguage.japanese => const ['月曜日', '火曜日', '水曜日', '木曜日', '金曜日', '土曜日', '日曜日'],
      VoiceLanguage.french => const ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'],
    };
    final months = switch (lang) {
      VoiceLanguage.english => const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
      VoiceLanguage.indonesian => const ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'],
      VoiceLanguage.spanish => const ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'],
      VoiceLanguage.japanese => const ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月'],
      VoiceLanguage.french => const ['Janv', 'Févr', 'Mars', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sept', 'Oct', 'Nov', 'Déc'],
    };
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

/// Modal Sheet Kalender untuk menampilkan Streaks dan Riwayat Drill harian.
class _CalendarModalSheet extends ConsumerStatefulWidget {
  const _CalendarModalSheet({
    required this.initialMonth,
    required this.lang,
  });

  final DateTime initialMonth;
  final VoiceLanguage lang;

  @override
  ConsumerState<_CalendarModalSheet> createState() => _CalendarModalSheetState();
}

class _CalendarModalSheetState extends ConsumerState<_CalendarModalSheet> {
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    _focusedMonth = DateTime(widget.initialMonth.year, widget.initialMonth.month);
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    });
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static List<String> monthNames(VoiceLanguage lang) => switch (lang) {
        VoiceLanguage.english => const [
            'January', 'February', 'March', 'April', 'May', 'June',
            'July', 'August', 'September', 'October', 'November', 'December'
          ],
        VoiceLanguage.indonesian => const [
            'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
            'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
          ],
        VoiceLanguage.spanish => const [
            'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
            'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
          ],
        VoiceLanguage.japanese => const [
            '1月', '2月', '3月', '4月', '5月', '6月',
            '7月', '8月', '9月', '10月', '11月', '12月'
          ],
        VoiceLanguage.french => const [
            'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
            'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
          ],
      };

  static List<String> weekHeaders(VoiceLanguage lang) => switch (lang) {
        VoiceLanguage.english => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
        VoiceLanguage.indonesian => const ['S', 'S', 'R', 'K', 'J', 'S', 'M'],
        VoiceLanguage.spanish => const ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
        VoiceLanguage.japanese => const ['月', '火', '水', '木', '金', '土', '日'],
        VoiceLanguage.french => const ['L', 'M', 'M', 'J', 'V', 'S', 'D'],
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statsMap = ref.watch(dailyStatsProvider);
    final lang = widget.lang;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final firstDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startOfGrid = firstDayOfMonth.subtract(Duration(days: firstDayOfMonth.weekday - 1));

    final streak = streakDays(statsMap);
    final streakWeeks = (streak / 7).ceil();

    final lastDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    var monthActiveCount = 0;
    for (var d = 1; d <= lastDayOfMonth.day; d++) {
      final key = _dayKey(DateTime(_focusedMonth.year, _focusedMonth.month, d));
      if ((statsMap[key]?.sessions ?? 0) > 0) {
        monthActiveCount++;
      }
    }

    final monthTitle = '${monthNames(lang)[_focusedMonth.month - 1]} ${_focusedMonth.year}';
    final headers = weekHeaders(lang);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Wording Headline & Subtitle
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                height: 1.15,
              ),
              children: [
                TextSpan(
                  text: tr(
                    lang,
                    en: streak > 0 ? "You're on a\n" : 'Start your\n',
                    id: streak > 0 ? 'Kamu sedang dalam\n' : 'Mulai\n',
                    es: streak > 0 ? '¡Estás en una\n' : 'Comienza tu\n',
                    ja: streak > 0 ? '現在\n' : '最初の\n',
                    fr: streak > 0 ? 'Vous êtes sur une\n' : 'Commencez votre\n',
                  ),
                ),
                TextSpan(
                  text: tr(
                    lang,
                    en: streak > 0 ? '$streak-day streak' : 'first streak',
                    id: streak > 0 ? 'streak $streak hari' : 'streak pertama kamu',
                    es: streak > 0 ? 'racha de $streak días' : 'primera racha',
                    ja: streak > 0 ? '$streak日連続記録中' : 'ストリークを達成',
                    fr: streak > 0 ? 'série de $streak jours' : 'première série',
                  ),
                  style: TextStyle(color: scheme.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              lang,
              en: streak > 0
                  ? "Keep it up! Follow your plan every day and don't let your streak reset."
                  : 'Complete a workout today to build your streak and stay consistent.',
              id: streak > 0
                  ? 'Pertahankan! Latihan setiap hari dan jangan biarkan streak kamu terputus.'
                  : 'Selesaikan latihan hari ini untuk mulai membangun streak harian kamu.',
              es: streak > 0
                  ? '¡Sigue así! Entrena cada día y no dejes que se reinicie tu racha.'
                  : 'Completa un entrenamiento hoy para construir tu racha y mantener la constancia.',
              ja: streak > 0
                  ? 'その調子！毎日計画に従って、リセットさせないようにしましょう。'
                  : '本日のワークアウトを完了して連続記録をスタートさせましょう。',
              fr: streak > 0
                  ? 'Continuez ainsi ! Suivez votre programme chaque jour et ne laissez pas votre série se réinitialiser.'
                  : 'Terminez un entraînement aujourd\'hui pour développer votre série.',
            ),
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),

          // Your streak & Streak activities row
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(lang, en: 'Your streak', id: 'Streak kamu', es: 'Tu racha', ja: '現在のストリーク', fr: 'Votre série'),
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    streakWeeks > 0
                        ? '$streakWeeks ${tr(lang, en: 'weeks', id: 'minggu', es: 'semanas', ja: '週間', fr: 'semaines')}'
                        : '$streak ${tr(lang, en: 'days', id: 'hari', es: 'días', ja: '日間', fr: 'jours')}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(width: 32),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(lang, en: 'Streak activities', id: 'Aktivitas streak', es: 'Actividades de racha', ja: 'ストリークアクティビティ', fr: 'Activités de série'),
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$monthActiveCount',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Month Navigation Header
          Row(
            children: [
              Text(
                monthTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                onPressed: _prevMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                onPressed: _nextMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Weekday Header Row
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Center(
                    child: Text(
                      headers[col],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Calendar Grid
          for (var weekRow = 0; weekRow < 5; weekRow++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (var dayCol = 0; dayCol < 7; dayCol++)
                    Builder(
                      builder: (context) {
                        final cellDate = startOfGrid.add(Duration(days: weekRow * 7 + dayCol));
                        final isCurrentMonth = cellDate.month == _focusedMonth.month;
                        final isToday = cellDate.year == todayDate.year &&
                            cellDate.month == todayDate.month &&
                            cellDate.day == todayDate.day;
                        final key = _dayKey(cellDate);
                        final dayStat = statsMap[key] ?? const DayStat();
                        final hasWorkout = dayStat.sessions > 0 || dayStat.rounds > 0;

                        return Expanded(
                          child: Center(
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasWorkout
                                    ? scheme.primary
                                    : (isToday ? Colors.transparent : scheme.surfaceContainerHighest.withValues(alpha: 0.5)),
                                border: isToday
                                    ? Border.all(color: Colors.white, width: 2)
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: hasWorkout
                                  ? const Icon(Icons.sports_mma_rounded, size: 16, color: Colors.white)
                                  : Text(
                                      '${cellDate.day}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                                        color: !isCurrentMonth
                                            ? scheme.onSurfaceVariant.withValues(alpha: 0.3)
                                            : scheme.onSurface,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu section dengan ikon, goal, dan tiga pill statistik.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pills,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<(String, String)> pills;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (value, label) in pills) ...[
                Expanded(
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          value,
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          label,
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
                if (label != pills.last.$2) const SizedBox(width: 8),
              ],
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// Grid heatmap 12 minggu (7 baris × 12 kolom).
class _Heatmap extends StatelessWidget {
  const _Heatmap({
    required this.stats,
    required this.scheme,
    required this.language,
    required this.goalRounds,
  });

  final Map<String, DayStat> stats;
  final ColorScheme scheme;
  final VoiceLanguage language;
  final int goalRounds;

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final endDay = todayDate;
    final startDay = endDay.subtract(const Duration(days: 83));
    final startMonday = startDay.subtract(Duration(days: startDay.weekday - 1));

    final weekHeaders = switch (language) {
      VoiceLanguage.english => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
      VoiceLanguage.indonesian => const ['S', 'S', 'R', 'K', 'J', 'S', 'M'],
      VoiceLanguage.spanish => const ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
      VoiceLanguage.japanese => const ['月', '火', '水', '木', '金', '土', '日'],
      VoiceLanguage.french => const ['L', 'M', 'M', 'J', 'V', 'S', 'D'],
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var row = 0; row < 7; row++)
              SizedBox(
                height: 18,
                child: Center(
                  child: Text(
                    weekHeaders[row],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var col = 0; col < 12; col++)
                Column(
                  children: [
                    for (var row = 0; row < 7; row++)
                      Builder(
                        builder: (context) {
                          final cellDate = startMonday.add(Duration(days: col * 7 + row));
                          final isFuture = cellDate.isAfter(todayDate);
                          final key = _dayKey(cellDate);
                          final dayStat = stats[key] ?? const DayStat();
                          final rounds = dayStat.rounds;

                          Color cellColor;
                          if (isFuture) {
                            cellColor = scheme.surfaceContainerHighest.withValues(alpha: 0.3);
                          } else if (rounds == 0) {
                            cellColor = scheme.surfaceContainerHighest;
                          } else {
                            final ratio = (rounds / goalRounds).clamp(0.2, 1.0);
                            cellColor = scheme.primary.withValues(alpha: ratio);
                          }

                          return Container(
                            margin: const EdgeInsets.all(2),
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: cellColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        },
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bar chart 7 hari terakhir (Senin–Minggu).
class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({
    required this.week,
    required this.scheme,
    required this.language,
  });

  final List<(DateTime, DayStat)> week;
  final ColorScheme scheme;
  final VoiceLanguage language;

  @override
  Widget build(BuildContext context) {
    final maxSeconds = week.map((e) => e.$2.seconds).reduce((a, b) => a > b ? a : b);
    final ceiling = maxSeconds == 0 ? 600 : (maxSeconds * 1.2).ceil();

    final dayLabels = switch (language) {
      VoiceLanguage.english => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      VoiceLanguage.indonesian => const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
      VoiceLanguage.spanish => const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'],
      VoiceLanguage.japanese => const ['月', '火', '水', '木', '金', '土', '日'],
      VoiceLanguage.french => const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'],
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 7; i++)
          Builder(
            builder: (context) {
              final (date, stat) = week[i];
              final minutes = stat.seconds ~/ 60;
              final fraction = (stat.seconds / ceiling).clamp(0.05, 1.0);

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    minutes > 0 ? '${minutes}m' : '',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: 100 * fraction,
                    decoration: BoxDecoration(
                      color: stat.seconds > 0
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dayLabels[date.weekday - 1],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
