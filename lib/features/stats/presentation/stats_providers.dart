import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Statistik latihan untuk satu hari.
@immutable
class DayStat {
  const DayStat({
    this.sessions = 0,
    this.rounds = 0,
    this.seconds = 0,
    this.punches = 0,
  });

  final int sessions;
  final int rounds;
  final int seconds;
  final int punches;

  DayStat operator +(DayStat other) => DayStat(
        sessions: sessions + other.sessions,
        rounds: rounds + other.rounds,
        seconds: seconds + other.seconds,
        punches: punches + other.punches,
      );

  Map<String, Object> toJson() => {
        's': sessions,
        'r': rounds,
        'sec': seconds,
        'p': punches,
      };

  static DayStat fromJson(Map<String, dynamic> json) => DayStat(
        sessions: json['s'] as int? ?? 0,
        rounds: json['r'] as int? ?? 0,
        seconds: json['sec'] as int? ?? 0,
        punches: json['p'] as int? ?? 0,
      );
}

String _dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _fromKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

/// Catatan statistik harian; kunci adalah `yyyy-MM-dd`.
final dailyStatsProvider =
    NotifierProvider<DailyStatsNotifier, Map<String, DayStat>>(DailyStatsNotifier.new);

class DailyStatsNotifier extends Notifier<Map<String, DayStat>> {
  static const _key = 'stats.v1';

  @override
  Map<String, DayStat> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          entry.key: DayStat.fromJson(entry.value as Map<String, dynamic>),
      };
    } on Object {
      return {};
    }
  }

  /// Mencatat satu sesi latihan yang baru selesai.
  Future<void> logSession({
    required int rounds,
    required int seconds,
    required int punches,
  }) async {
    final today = _dayKey(DateTime.now());
    final next = {
      ...state,
      today: (state[today] ?? const DayStat()) +
          DayStat(sessions: 1, rounds: rounds, seconds: seconds, punches: punches),
    };
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(
      _key,
      jsonEncode({for (final e in next.entries) e.key: e.value.toJson()}),
    );
  }

  /// Statistik `days` hari terakhir diurutkan dari yang paling lama.
  List<(DateTime, DayStat)> lastDays(int days) {
    final today = DateTime.now();
    return [
      for (var i = days - 1; i >= 0; i--)
        (
          DateTime(today.year, today.month, today.day - i),
          state[_dayKey(DateTime(today.year, today.month, today.day - i))] ??
              const DayStat()
        ),
    ];
  }
}

/// Total seluruh catatan (untuk ringkasan bulan berjalan).
DayStat totalsFor(Iterable<(DateTime, DayStat)> entries) => entries
    .map((e) => e.$2)
    .fold(const DayStat(), (a, b) => a + b);
