import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dashboard statistik latihan: ringkasan ronde, heatmap 12 minggu,
/// dan bar chart 7 hari (mengikuti desain canvas).
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  static const _weeks = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stats = ref.watch(dailyStatsProvider);
    final settings = ref.watch(settingsProvider).value;
    final notifier = ref.read(dailyStatsProvider.notifier);

    final week = notifier.lastDays(7);
    final weekTotals = totalsFor(week);
    final goalRounds = (settings?.rounds ?? 5) * 5;
    final targetPct = goalRounds <= 0 ? 0 : (weekTotals.rounds * 100 ~/ goalRounds).clamp(0, 100);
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
                    Text('Statistik', style: theme.textTheme.headlineMedium),
                    Text(
                      _formatDate(DateTime.now()),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ringkasan bulan ini',
                onPressed: () => _showMonthSummary(context, ref),
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.sports_mma,
            title: 'Ronde Latihan',
            subtitle: 'Goal : ${settings?.rounds ?? 5} ronde | 4 hari pekan ini',
            pills: [
              ('${weekTotals.rounds}', 'Ronde selesai'),
              ('$targetPct%', 'Target'),
              ('${weekTotals.punches}', 'Pukulan'),
            ],
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _Heatmap(stats: stats, scheme: scheme),
            ),
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.timer_outlined,
            title: 'Waktu Latihan',
            subtitle: 'Goal : 4 sesi | 100 menit pekan ini',
            pills: [
              ('${weekTotals.sessions}', 'Sesi pekan ini'),
              ('${weekTotals.seconds ~/ 60}m', 'Total pekan ini'),
              ('$avgMinutes mnt', 'Rata-rata sesi'),
            ],
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _WeeklyBars(week: week, scheme: scheme),
            ),
          ),
        ],
      ),
    );
  }

  void _showMonthSummary(BuildContext context, WidgetRef ref) {
    final statsMap = ref.read(dailyStatsProvider);
    final now = DateTime.now();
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
        title: const Text('Bulan ini'),
        content: Text(
          '$activeDays hari latihan\n'
          '${totals.sessions} sesi\n'
          '${totals.rounds} ronde\n'
          '${totals.punches} pukulan',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        ],
      ),
    );
  }

  static String _keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _formatDate(DateTime d) {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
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
  const _Heatmap({required this.stats, required this.scheme});

  final Map<String, DayStat> stats;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = todayDate.subtract(const Duration(days: 83));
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
                    StatsPage._weeks[row],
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
                          final day = start.add(Duration(days: col * 7 + row));
                          final stat = stats[_dayKey(day)] ?? const DayStat();
                          final isToday = day == DateTime(today.year, today.month, today.day);
                          final color = stat.sessions == 0
                              ? scheme.surfaceContainerHighest
                              : isToday || stat.rounds >= 8
                                  ? scheme.primary
                                  : scheme.primary.withValues(alpha: 0.25);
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
  const _WeeklyBars({required this.week, required this.scheme});

  final List<(DateTime, DayStat)> week;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final maxMinutes = week.fold<int>(1, (m, e) => m > e.$2.seconds ? m : e.$2.seconds ~/ 60);
    final today = DateTime.now();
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
                  StatsPage._weeks[day.weekday - 1],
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
