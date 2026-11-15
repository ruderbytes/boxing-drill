import 'dart:convert';

import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/drill/presentation/drill_controller.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      return Map<String, DayStat>.fromEntries([
        for (final entry in decoded.entries)
          MapEntry(entry.key, DayStat.fromJson(entry.value as Map<String, dynamic>)),
      ]);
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

/// Akumulator statistik satu sesi drill.
///
/// Menghitung transisi fase (work → rest → work …) secara progresif, dan
/// mencatat porsi yang sudah dikerjakan bila sesi dihentikan di tengah ronde.
class SessionAccumulator {
  int _rounds = 0;
  int _seconds = 0;
  double _punches = 0;

  bool get _empty => _rounds == 0 && _seconds == 0 && _punches == 0;

  void reset() {
    _rounds = 0;
    _seconds = 0;
    _punches = 0;
  }

  /// Dipanggil untuk setiap perubahan state drill.
  void addTransition(
    DrillState? prev,
    DrillState next, {
    required int roundSeconds,
    required int restSeconds,
    required double avgPunches,
  }) {
    if (prev == null) return;
    final wasActive = prev.isActive;
    final isActive = next.isActive;

    // Mulai sesi baru: pastikan akumulator bersih.
    if (!wasActive && isActive) {
      reset();
      return;
    }

    if (wasActive) {
      switch ((prev.phase, next.phase)) {
        case (DrillPhase.work, DrillPhase.rest):
        case (DrillPhase.work, DrillPhase.finished):
          // Satu ronde penuh selesai.
          _rounds += 1;
          _seconds += roundSeconds;
          _punches += avgPunches;
        case (DrillPhase.rest, DrillPhase.work):
        case (DrillPhase.rest, DrillPhase.finished):
          _seconds += restSeconds;
        case (DrillPhase.work, DrillPhase.idle):
          // Dihentikan di tengah ronde: catat porsi yang sudah dikerjakan.
          if (roundSeconds > 0) {
            final elapsed = (roundSeconds - prev.remaining.inSeconds).clamp(0, roundSeconds);
            _seconds += elapsed;
            _punches += avgPunches * elapsed / roundSeconds;
          }
        case (DrillPhase.rest, DrillPhase.idle):
          if (restSeconds > 0) {
            _seconds += (restSeconds - prev.remaining.inSeconds).clamp(0, restSeconds);
          }
        default:
          break;
      }
      return;
    }
  }

  /// Kembalikan total sesi dan kosongkan akumulator.
  (int, int, int) flush() {
    if (_empty) return (0, 0, 0);
    final result = (_rounds, _seconds, _punches.round());
    reset();
    return result;
  }
}

/// Panjang streak latihan: hari beruntun dengan >=1 sesi, diakhiri hari ini
/// (atau kemarin bila hari ini belum latihan).
int streakDays(Map<String, DayStat> stats) {
  bool hasSession(DateTime d) => (stats[_dayKey(d)]?.sessions ?? 0) > 0;
  var day = DateTime.now();
  if (!hasSession(day)) day = day.subtract(const Duration(days: 1));
  var streak = 0;
  while (hasSession(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Perekam sesi latihan: mendengarkan state drill lalu mencatat statistiknya.
/// Harus di-watch dari root app agar tetap aktif dari tab mana pun user
/// menyelesaikan atau menghentikan latihan.
final statsRecorderProvider = Provider<void>((ref) {
  final accumulator = SessionAccumulator();

  void flush() {
    final (rounds, seconds, punches) = accumulator.flush();
    if (rounds == 0 && seconds == 0 && punches == 0) return;
    ref.read(dailyStatsProvider.notifier).logSession(
          rounds: rounds,
          seconds: seconds,
          punches: punches,
        );
  }

  ref.listen(drillControllerProvider, (prev, next) {
    final settings = ref.read(settingsProvider).value;
    final combos = ref.read(comboListProvider).value ?? const <Combo>[];
    final active = combos.where((c) => c.enabled).toList();
    final avgPunches = active.isEmpty
        ? 0.0
        : active.map((c) => c.punches.length).reduce((a, b) => a + b) / active.length;

    accumulator.addTransition(
      prev,
      next,
      roundSeconds: settings?.roundSeconds ?? 0,
      restSeconds: settings?.restSeconds ?? 0,
      avgPunches: avgPunches,
    );

    // Flush saat sesi tuntas atau dihentikan (kembali ke idle).
    if (!next.isActive) flush();
  });
});
