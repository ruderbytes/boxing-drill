import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dashboard statistik latihan: ringkasan ronde, heatmap 12 minggu,
/// dan bar chart 7 hari (mengikuti desain canvas).
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  static const _weeksEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weeksId = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stats = ref.watch(dailyStatsProvider);
    final settings = ref.watch(settingsProvider).value;
    final notifier = ref.read(dailyStatsProvider.notifier);
    final lang = settings?.voiceLanguage ?? VoiceLanguage.english;
    final isEn = lang == VoiceLanguage.english;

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
                    Text(isEn ? 'Statistics' : 'Statistik', style: theme.textTheme.headlineMedium),
                    Text(
                      _formatDate(DateTime.now(), lang),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isEn ? 'Calendar & Streaks' : 'Kalender & Streaks',
                onPressed: () => _showCalendarSheet(context, ref, lang),
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.sports_mma,
            title: isEn ? 'Workout Rounds' : 'Ronde Latihan',
            subtitle: isEn
                ? 'Goal: $targetRoundsWeek rounds | $activeDaysThisWeek days active this week'
                : 'Target: $targetRoundsWeek ronde | $activeDaysThisWeek hari aktif pekan ini',
            pills: [
              ('${weekTotals.rounds}', isEn ? 'Completed' : 'Ronde selesai'),
              ('$targetPct%', isEn ? 'Target' : 'Target'),
              ('${weekTotals.punches}', isEn ? 'Punches' : 'Pukulan'),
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
            title: isEn ? 'Workout Time' : 'Waktu Latihan',
            subtitle: isEn
                ? 'Goal: 5 sessions | $targetMinutesWeek min this week'
                : 'Target: 5 sesi | $targetMinutesWeek menit pekan ini',
            pills: [
              ('${weekTotals.sessions}', isEn ? 'Sessions' : 'Sesi pekan ini'),
              ('${weekTotals.seconds ~/ 60}m', isEn ? 'Total' : 'Total pekan ini'),
              ('$avgMinutes ${isEn ? 'min' : 'mnt'}', isEn ? 'Avg session' : 'Rata-rata sesi'),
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
        isEn: lang == VoiceLanguage.english,
      ),
    );
  }

  static String _formatDate(DateTime d, VoiceLanguage lang) {
    final isEn = lang == VoiceLanguage.english;
    final days = isEn
        ? ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
        : ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final months = isEn
        ? ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
        : ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

/// Modal Sheet Kalender untuk menampilkan Streaks dan Riwayat Drill harian.
class _CalendarModalSheet extends ConsumerStatefulWidget {
  const _CalendarModalSheet({
    required this.initialMonth,
    required this.isEn,
  });

  final DateTime initialMonth;
  final bool isEn;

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

  static const _monthNamesEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  static const _monthNamesId = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statsMap = ref.watch(dailyStatsProvider);
    final isEn = widget.isEn;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    // Calculate start of grid (Monday of first week)
    final firstDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startOfGrid = firstDayOfMonth.subtract(Duration(days: firstDayOfMonth.weekday - 1));

    // Calculate streak stats
    final streak = streakDays(statsMap);
    final streakWeeks = (streak / 7).ceil();

    // Active days in this month
    final lastDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    var monthActiveCount = 0;
    for (var d = 1; d <= lastDayOfMonth.day; d++) {
      final key = _dayKey(DateTime(_focusedMonth.year, _focusedMonth.month, d));
      if ((statsMap[key]?.sessions ?? 0) > 0) {
        monthActiveCount++;
      }
    }

    final monthTitle = '${(isEn ? _monthNamesEn : _monthNamesId)[_focusedMonth.month - 1]} ${_focusedMonth.year}';
    final weekHeaders = isEn ? ['M', 'T', 'W', 'T', 'F', 'S', 'S'] : ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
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
                  text: isEn
                      ? (streak > 0 ? "You're on a\n" : 'Start your\n')
                      : (streak > 0 ? 'Kamu sedang dalam\n' : 'Mulai\n'),
                ),
                TextSpan(
                  text: isEn
                      ? (streak > 0 ? '$streak-day ' : 'first ')
                      : (streak > 0 ? 'streak $streak hari' : 'streak pertama kamu'),
                  style: TextStyle(color: scheme.primary),
                ),
                if (isEn)
                  TextSpan(text: streak > 0 ? 'streak' : 'streak'),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isEn
                ? (streak > 0
                    ? "Keep it up! Follow your plan every day and don't let your streak reset."
                    : 'Complete a workout today to build your streak and stay consistent.')
                : (streak > 0
                    ? 'Pertahankan! Latihan setiap hari dan jangan biarkan streak kamu terputus.'
                    : 'Selesaikan latihan hari ini untuk mulai membangun streak harian kamu.'),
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
                    isEn ? 'Your streak' : 'Streak kamu',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    streakWeeks > 0
                        ? '$streakWeeks ${isEn ? 'weeks' : 'minggu'}'
                        : '$streak ${isEn ? 'days' : 'hari'}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(width: 32),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEn ? 'Streak activities' : 'Aktivitas streak',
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

          // Month Navigation Header (di bawah wording & ringkasan streak)
          Row(
            children: [
              Text(
                monthTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                onPressed: _prevMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                onPressed: _nextMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Weekday Header Row (M T W T F S S + 8th column)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Text(
                    weekHeaders[col],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const Expanded(child: SizedBox()),
            ],
          ),
          const SizedBox(height: 10),

          // Calendar Grid (Week Rows)
          for (var weekRow = 0; weekRow < 5; weekRow++) ...[
            Builder(
              builder: (context) {
                var weekActiveCount = 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      // 7 Day Cells
                      for (var dayCol = 0; dayCol < 7; dayCol++) ...[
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

                            if (hasWorkout) weekActiveCount++;

                            return Expanded(
                              child: Center(
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasWorkout
                                        ? Colors.white
                                        : (isToday ? Colors.transparent : scheme.surfaceContainerHighest.withValues(alpha: 0.5)),
                                    border: isToday
                                        ? Border.all(color: Colors.white, width: 2)
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: hasWorkout
                                      ? const Icon(Icons.sports_mma_rounded, size: 18, color: Colors.black)
                                      : Text(
                                          '${cellDate.day}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isToday || hasWorkout ? FontWeight.w800 : FontWeight.w500,
                                            color: !isCurrentMonth
                                                ? scheme.onSurfaceVariant.withValues(alpha: 0.3)
                                                : (hasWorkout ? Colors.black : scheme.onSurface),
                                          ),
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      // 8th Column: Rightmost Week Streak Badge
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: weekActiveCount > 0
                                  ? scheme.surfaceContainerHighest
                                  : Colors.transparent,
                              border: Border.all(
                                color: weekActiveCount > 0 ? scheme.outlineVariant : scheme.outline.withValues(alpha: 0.3),
                              ),
                            ),
                            child: weekActiveCount > 0
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.local_fire_department_rounded, size: 14, color: Color(0xFFFF4B4B)),
                                      Text(
                                        '$weekActiveCount',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  )
                                : Icon(Icons.circle_outlined, size: 16, color: scheme.outline.withValues(alpha: 0.4)),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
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
    final theme = Theme.of(context);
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: scheme.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < pills.length; i++) ...[
                Expanded(
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(pills[i].$1, style: theme.textTheme.titleSmall),
                        Text(pills[i].$2, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                if (i < pills.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// Dot-grid 7 hari x 12 minggu seperti desain.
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

  /// Target ronde harian (dari pengaturan) sebagai basis level opasitas.
  final int goalRounds;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final mondayOfThisWeek = todayDate.subtract(Duration(days: todayDate.weekday - 1));
    final weekLabels = language == VoiceLanguage.english ? StatsPage._weeksEn : StatsPage._weeksId;
    return Column(
      children: [
        for (var row = 0; row < 7; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  child: Text(
                    weekLabels[row],
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 9, color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 4),
                for (var col = 0; col < 12; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // col = 0: pekan ini (paling kiri dekat label)
                          // col = 1..11: pekan-pekan sebelumnya
                          final weekStart = mondayOfThisWeek.subtract(Duration(days: col * 7));
                          final day = weekStart.add(Duration(days: row));
                          final stat = stats[_dayKey(day)] ?? const DayStat();
                          final isToday = day == todayDate;
                          Color color;
                          if (stat.sessions == 0) {
                            color = scheme.surfaceContainerHighest;
                          } else if (isToday) {
                            color = scheme.primary;
                          } else {
                            // Level opasitas seperti contribution graph GitHub:
                            // naik mengikuti porsi ronde harian vs target.
                            final ratio = goalRounds <= 0 ? 1.0 : stat.rounds / goalRounds;
                            final alpha = switch (ratio) {
                              >= 1 => 1.0,
                              >= 0.66 => 0.75,
                              >= 0.33 => 0.5,
                              _ => 0.25,
                            };
                            color = scheme.primary.withValues(alpha: alpha);
                          }
                          return Container(
                            height: 16,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Bar chart 7 hari terakhir (menit latihan).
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
    final maxMinutes = week.fold<int>(1, (m, e) => m > e.$2.seconds ? m : e.$2.seconds ~/ 60);
    final today = DateTime.now();
    final weekLabels = language == VoiceLanguage.english ? StatsPage._weeksEn : StatsPage._weeksId;
    return Column(
      children: [
        SizedBox(
          height: 72,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (day, stat) in week)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Background bar kosong untuk semua hari (mirip heatmap)
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        // Fill bar aktif jika ada data menit latihan
                        if (stat.seconds > 0)
                          FractionallySizedBox(
                            heightFactor: ((stat.seconds ~/ 60) / maxMinutes).clamp(0.08, 1.0),
                            widthFactor: 1.0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: day.day == today.day
                                    ? scheme.primary
                                    : scheme.primary.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final (day, _) in week)
              Expanded(
                child: Text(
                  weekLabels[day.weekday - 1],
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontSize: 9, color: scheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
