import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:flutter/foundation.dart';

@immutable
class Combo {
  const Combo({
    required this.id,
    required this.punches,
    this.enabled = true,
  });

  final String id;
  final List<Punch> punches;
  final bool enabled;

  /// Contoh: "1-1-2".
  String get label => punches.map((p) => p.code).join('-');

  Combo copyWith({bool? enabled}) =>
      Combo(id: id, punches: punches, enabled: enabled ?? this.enabled);
}
