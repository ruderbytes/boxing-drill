import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Punch.parseSequence', () {
    test('parses dash separated input', () {
      expect(Punch.parseSequence('1-1-2'), [Punch.jab, Punch.jab, Punch.cross]);
    });

    test('accepts defense moves and lowercase', () {
      expect(Punch.parseSequence('1-2-s-r-b'), [
        Punch.jab,
        Punch.cross,
        Punch.slip,
        Punch.roll,
        Punch.block,
      ]);
    });

    test('accepts compact and space separated input', () {
      expect(Punch.parseSequence('112'), Punch.parseSequence('1 1 2'));
    });

    test('parses two-letter codes and mixed categories', () {
      expect(Punch.parseSequence('1-2-S-PB-F'), [
        Punch.jab,
        Punch.cross,
        Punch.slip,
        Punch.pullBack,
        Punch.forward,
      ]);
      expect(Punch.shoulderRoll.category, MovementCategory.defense);
      expect(Punch.shuffle.category, MovementCategory.footwork);
    });

    test('rejects unknown codes and empty input', () {
      expect(Punch.parseSequence('1-9'), isNull);
      expect(Punch.parseSequence('  '), isNull);
    });
  });
}
