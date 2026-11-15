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
                tooltip: isEn ? 'This month\'s summary' : 'Ringkasan bulan ini',
                onPressed: () => _showMonthSummary(context, ref, lang),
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

  void _showMonthSummary(BuildContext context, WidgetRef ref, VoiceLanguage lang) {
    final statsMap = ref.read(dailyStatsProvider);
    final now = DateTime.now();
    final isEn = lang == VoiceLanguage.english;
    final monthDays = [
      for (var d = 1; d <= now.day; d++)
        (
          DateTime(now.year, now.month, d),
          statsMap[_keyOf(DateTime(now.year, now.month, d))] ?? const DayStat()
        ),
    ];
    final totals = totalsFor(monthDays);
    final activeDays = monthDays.where((e) => e.$2.sessions > 0).length;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEn ? 'This Month' : 'Bulan ini'),
        content: Text(
          isEn
              ? '$activeDays workout days\n'
                '${totals.sessions} sessions\n'
                '${totals.rounds} rounds\n'
                '${totals.punches} punches'
              : '$activeDays hari latihan\n'
                '${totals.sessions} sesi\n'
                '${totals.rounds} ronde\n'
                '${totals.punches} pukulan',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isEn ? 'Close' : 'Tutup'),
          ),
        ],
      ),
    );
  }

  static String _keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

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
