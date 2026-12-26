import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/domain/entities/preset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Preset Domain & Entity Tests', () {
    test('Preset.fromSettings copies all rhythm, time, and shuffle values', () {
      const settings = DrillSettings(
        rounds: 6,
        roundSeconds: 150,
        restSeconds: 45,
        prepSeconds: 10,
        comboPauseSeconds: 1.8,
        punchGapSeconds: 0.4,
        shuffle: false,
      );

      final preset = Preset.fromSettings(
        id: 'test-1',
        name: 'Pro Sparring',
        settings: settings,
      );

      expect(preset.rounds, 6);
      expect(preset.roundSeconds, 150);
      expect(preset.restSeconds, 45);
      expect(preset.prepSeconds, 10);
      expect(preset.comboPauseSeconds, 1.8);
      expect(preset.punchGapSeconds, 0.4);
      expect(preset.shuffle, false);

      final applied = preset.applyTo(const DrillSettings());
      expect(applied.rounds, 6);
      expect(applied.roundSeconds, 150);
      expect(applied.restSeconds, 45);
      expect(applied.prepSeconds, 10);
      expect(applied.comboPauseSeconds, 1.8);
      expect(applied.punchGapSeconds, 0.4);
      expect(applied.shuffle, false);
    });

    test('Built-in presets contain correct initial values', () {
      expect(Preset.builtIns.length, 6);

      final amateur = Preset.builtIns.firstWhere((p) => p.id == 'builtin-amateur');
      expect(amateur.rounds, 3);
      expect(amateur.roundSeconds, 180);
      expect(amateur.restSeconds, 60);
      expect(amateur.prepSeconds, 5);
      expect(amateur.isPro, isFalse);

      final defense = Preset.builtIns.firstWhere((p) => p.id == 'builtin-defense-counter');
      expect(defense.rounds, 6);
      expect(defense.roundSeconds, 180);
      expect(defense.restSeconds, 45);
      expect(defense.isPro, isTrue);

      final championship = Preset.builtIns.firstWhere((p) => p.id == 'builtin-championship');
      expect(championship.rounds, 12);
      expect(championship.roundSeconds, 180);
      expect(championship.restSeconds, 60);
      expect(championship.prepSeconds, 5);
      expect(championship.isPro, isTrue);
    });
  });
}
