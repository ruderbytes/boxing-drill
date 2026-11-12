import 'dart:convert';

import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsComboRepository implements ComboRepository {
  SharedPrefsComboRepository(this._prefs);

  static const _key = 'combos.v1';
  static const _seed = ['1-2', '1-1-2', '1-2-3-2', '1-2-5-2', '1-2-3-6-3-2', '1-2-S-2-3'];

  final SharedPreferences _prefs;

  @override
  Future<List<Combo>> load() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return _seedCombos();
    try {
      final items = jsonDecode(raw) as List<dynamic>;
      return [for (final item in items) _decode(item as Map<String, dynamic>)];
    } on Object {
      return _seedCombos();
    }
  }

  @override
  Future<void> save(List<Combo> combos) async {
    final json = jsonEncode([for (final c in combos) _encode(c)]);
    await _prefs.setString(_key, json);
  }

  List<Combo> _seedCombos() => [
        for (final (index, seq) in _seed.indexed)
          Combo(id: 'seed-$index', punches: Punch.parseSequence(seq)!),
      ];

  Map<String, Object> _encode(Combo c) =>
      {'id': c.id, 'seq': c.label, 'enabled': c.enabled};

  Combo _decode(Map<String, dynamic> json) {
    final punches = Punch.parseSequence(json['seq'] as String);
    if (punches == null) throw const FormatException('Invalid combo');
    return Combo(
      id: json['id'] as String,
      punches: punches,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}
