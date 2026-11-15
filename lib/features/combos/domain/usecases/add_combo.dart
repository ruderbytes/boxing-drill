import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';

class InvalidComboException implements Exception {
  const InvalidComboException();
}

/// Masukan combo buatan pengguna dari builder.
class ComboInput {
  const ComboInput({
    required this.punches,
    this.name,
    this.description,
    this.difficulty,
  });

  final List<Punch> punches;
  final String? name;
  final String? description;
  final Difficulty? difficulty;
}

class AddCombo {
  const AddCombo(this._repository);

  final ComboRepository _repository;

  /// Mengembalikan daftar baru. Melempar [InvalidComboException] bila
  /// tidak ada gerakan yang dipilih.
  Future<List<Combo>> call(List<Combo> current, ComboInput input) async {
    if (input.punches.isEmpty) throw const InvalidComboException();

    final updated = [
      ...current,
      Combo(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        punches: List.of(input.punches),
        name: input.name?.trim(),
        description: input.description?.trim(),
        difficulty: input.difficulty,
      ),
    ];
    await _repository.save(updated);
    return updated;
  }
}
