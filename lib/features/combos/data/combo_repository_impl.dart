import 'dart:convert';

import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/repositories/combo_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Difficulty? _decodeDifficulty(Object? raw) {
  if (raw is! String) return null;
  for (final d in Difficulty.values) {
    if (d.name == raw) return d;
  }
  return null;
}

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

  Map<String, Object> _encode(Combo c) => {
        'id': c.id,
        'seq': c.label,
        'enabled': c.enabled,
        if (c.name != null) 'name': c.name!,
        if (c.description != null) 'description': c.description!,
        if (c.difficulty != null) 'difficulty': c.difficulty!.name,
      };

  Combo _decode(Map<String, dynamic> json) {
    final punches = Punch.parseSequence(json['seq'] as String);
    if (punches == null) throw const FormatException('Invalid combo');
    return Combo(
      id: json['id'] as String,
      punches: punches,
      enabled: json['enabled'] as bool? ?? true,
      name: json['name'] as String?,
      description: json['description'] as String?,
      difficulty: _decodeDifficulty(json['difficulty']),
    );
  }
}
