import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/drill/domain/entities/drill_state.dart';
import 'package:combo_caller/features/stats/presentation/stats_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('logSession menyimpan statistik hari ini dan persisten', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(container.dispose);

    expect(container.read(dailyStatsProvider), isEmpty);

    await container.read(dailyStatsProvider.notifier).logSession(
          rounds: 5,
          seconds: 900,
          punches: 60,
        );
    await container.read(dailyStatsProvider.notifier).logSession(
          rounds: 3,
          seconds: 600,
          punches: 36,
        );

    final stats = container.read(dailyStatsProvider);
    expect(stats.length, 1);
    expect(stats.values.first.rounds, 8);
    expect(stats.values.first.seconds, 1500);
    expect(stats.values.first.punches, 96);
    expect(stats.values.first.sessions, 2);

    // Baca ulang dari instance SharedPreferences yang sama: data persisten.
    final container2 = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(container2.dispose);
    expect(container2.read(dailyStatsProvider).values.first.rounds, 8);
  });

  test('lastDays mengembalikan N hari terakhir berurutan', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(container.dispose);

    final days = container.read(dailyStatsProvider.notifier).lastDays(7);
    expect(days.length, 7);
    final now = DateTime.now();
    expect(days.last.$1.day, now.day);
    expect(days.first.$2.sessions, 0);
  });

  test('totalsFor menjumlahkan beberapa hari', () {
    final total = totalsFor([
      (DateTime.now(), const DayStat(rounds: 5, punches: 30)),
      (DateTime.now(), const DayStat(rounds: 3, punches: 18)),
    ]);
    expect(total.rounds, 8);
    expect(total.punches, 48);
  });

  group('SessionAccumulator', () {
    const roundSeconds = 180;
    const restSeconds = 60;

    DrillState work(int round, {int remaining = 180, bool paused = false}) => DrillState(
          phase: DrillPhase.work,
          round: round,
          totalRounds: 3,
          remaining: Duration(seconds: remaining),
          paused: paused,
        );

    test('sesi penuh: ronde + istirahat terhitung semua', () {
      final acc = SessionAccumulator();
      acc.addTransition(
        null,
        work(1),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      acc.addTransition(
        work(1, remaining: 0),
        const DrillState(
          phase: DrillPhase.rest,
          round: 1,
          totalRounds: 3,
          remaining: Duration(seconds: restSeconds),
        ),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      acc.addTransition(
        const DrillState(
          phase: DrillPhase.rest,
          round: 1,
          totalRounds: 3,
          remaining: Duration(seconds: restSeconds),
        ),
        work(2),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      acc.addTransition(
        work(2),
        const DrillState(phase: DrillPhase.finished, totalRounds: 3),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      final (rounds, seconds, punches) = acc.flush();
      expect(rounds, 2);
      expect(seconds, 2 * roundSeconds + restSeconds);
      expect(punches, 20);
      expect(acc.flush(), (0, 0, 0)); // Sudah dikosongkan.
    });

    test('stop di tengah ronde: porsi waktu & pukulan tercatat', () {
      final acc = SessionAccumulator();
      acc.addTransition(
        null,
        work(1),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      // Berhenti saat sisa 60 detik dari 180 → 2/3 ronde dikerjakan.
      acc.addTransition(
        work(1, remaining: 60),
        const DrillState(phase: DrillPhase.idle),
        roundSeconds: roundSeconds,
        restSeconds: restSeconds,
        avgPunches: 10,
      );
      final (rounds, seconds, punches) = acc.flush();
      expect(rounds, 0);
      expect(seconds, 120);
      // Pukulan parsial dibulatkan: 10 × 120/180 = 6,67 → 7.
      expect(punches, 7);
    });
  });
}
