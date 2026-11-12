import 'package:combo_caller/features/combos/domain/entities/combo.dart';

abstract interface class ComboRepository {
  Future<List<Combo>> load();
  Future<void> save(List<Combo> combos);
}
