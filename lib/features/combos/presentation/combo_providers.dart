import 'package:combo_caller/core/providers.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/usecases/add_combo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final comboListProvider =
    AsyncNotifierProvider<ComboListNotifier, List<Combo>>(ComboListNotifier.new);

class ComboListNotifier extends AsyncNotifier<List<Combo>> {
  @override
  Future<List<Combo>> build() => ref.watch(comboRepositoryProvider).load();

  /// Melempar [InvalidComboException] bila tidak ada gerakan dipilih.
  Future<void> add(ComboInput input) async {
    final current = await future;
    final addCombo = AddCombo(ref.read(comboRepositoryProvider));
    state = AsyncData(await addCombo(current, input));
  }

  Future<void> toggle(String id, {required bool enabled}) => _update(
        (list) => [for (final c in list) c.id == id ? c.copyWith(enabled: enabled) : c],
      );

  Future<void> remove(String id) =>
      _update((list) => list.where((c) => c.id != id).toList());

  Future<void> _update(List<Combo> Function(List<Combo>) change) async {
    final next = change(await future);
    state = AsyncData(next);
    await ref.read(comboRepositoryProvider).save(next);
  }
}

/// Provider limit kuota combo kustom untuk pengguna gratis. Persisten di SharedPreferences.
final customComboLimitProvider =
    NotifierProvider<CustomComboLimitNotifier, int>(CustomComboLimitNotifier.new);

class CustomComboLimitNotifier extends Notifier<int> {
  static const _key = 'custom_combo_limit.v1';
  static const defaultLimit = 5;

  @override
  int build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getInt(_key) ?? defaultLimit;
  }

  Future<void> incrementLimit() async {
    state = state + 1;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_key, state);
  }
}
