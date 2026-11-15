/// Kategori gerakan dalam combo.
enum MovementCategory { punch, defense, footwork }

/// Satu gerakan dalam combo. [code] adalah kode yang dipilih pengguna
/// dari panel gerakan (tidak lagi diketik manual).
enum Punch {
  // Punch.
  jab('1', MovementCategory.punch),
  cross('2', MovementCategory.punch),
  leadHook('3', MovementCategory.punch),
  rearHook('4', MovementCategory.punch),
  leadUppercut('5', MovementCategory.punch),
  rearUppercut('6', MovementCategory.punch),
  overhand('OH', MovementCategory.punch),
  bodyHook('BH', MovementCategory.punch),
  bodyCross('BC', MovementCategory.punch),
  bodyUppercut('BU', MovementCategory.punch),

  // Defense.
  slip('S', MovementCategory.defense),
  roll('R', MovementCategory.defense),
  block('B', MovementCategory.defense),
  parry('P', MovementCategory.defense),
  catchMove('C', MovementCategory.defense),
  duck('D', MovementCategory.defense),
  weave('W', MovementCategory.defense),
  pullBack('PB', MovementCategory.defense),
  shoulderRoll('SR', MovementCategory.defense),
  cover('CV', MovementCategory.defense),

  // Footwork.
  forward('F', MovementCategory.footwork),
  backward('BK', MovementCategory.footwork),
  left('L', MovementCategory.footwork),
  right('RT', MovementCategory.footwork),
  pivotLeft('PL', MovementCategory.footwork),
  pivotRight('PR', MovementCategory.footwork),
  stepIn('SI', MovementCategory.footwork),
  stepOut('SO', MovementCategory.footwork),
  shuffle('SH', MovementCategory.footwork),
  circleLeft('CL', MovementCategory.footwork),
  circleRight('CR', MovementCategory.footwork);

  const Punch(this.code, this.category);

  final String code;
  final MovementCategory category;

  /// Semua gerakan pada satu kategori, untuk panel pemilihan.
  static List<Punch> byCategory(MovementCategory category) =>
      [for (final p in values) if (p.category == category) p];

  /// Gerakan bela diri (defense) — dipertahankan untuk kompatibilitas.
  bool get isDefense => category == MovementCategory.defense;

  static Punch? fromCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final punch in values) {
      if (punch.code == normalized) return punch;
    }
    return null;
  }

  /// Mengurai "1-1-2", "1-2-S-PB" atau "112". Token kode dua huruf seperti
  /// "PB" didahulukan, sisanya diurai per karakter. Mengembalikan null jika
  /// tidak valid.
  static List<Punch>? parseSequence(String input) {
    final tokens = input.split(RegExp(r'[\s,\-]+')).where((t) => t.isNotEmpty);
    final punches = <Punch>[];
    for (final token in tokens) {
      final movement = fromCode(token);
      if (movement != null) {
        punches.add(movement);
        continue;
      }
      final perChar = <Punch>[];
      for (final symbol in token.split('')) {
        final p = fromCode(symbol);
        if (p == null) return null;
        perChar.add(p);
      }
      punches.addAll(perChar);
    }
    return punches.isEmpty ? null : punches;
  }
}
