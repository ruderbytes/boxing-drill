import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';

class InvalidComboException implements Exception {
  const InvalidComboException();
}

class AddCombo {
  const AddCombo(this._repository);

  final ComboRepository _repository;

  /// Mengembalikan daftar baru. Melempar [InvalidComboException] bila input salah.
  Future<List<Combo>> call(List<Combo> current, String input) async {
    final punches = Punch.parseSequence(input);
    if (punches == null) throw const InvalidComboException();

    final updated = [
      ...current,
      Combo(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        punches: punches,
      ),
    ];
    await _repository.save(updated);
    return updated;
  }
}
