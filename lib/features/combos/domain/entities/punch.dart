/// Satu gerakan dalam combo. [code] adalah kode yang diketik pengguna.
enum Punch {
  jab('1'),
  cross('2'),
  leadHook('3'),
  rearHook('4'),
  leadUppercut('5'),
  rearUppercut('6'),
  slip('S'),
  roll('R'),
  block('B');

  const Punch(this.code);

  final String code;

  bool get isDefense => this == slip || this == roll || this == block;

  static Punch? fromCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final punch in values) {
      if (punch.code == normalized) return punch;
    }
    return null;
  }

  /// Mengurai "1-1-2", "1 2 s" atau "112". Mengembalikan null jika tidak valid.
  static List<Punch>? parseSequence(String input) {
    final symbols = input
        .split(RegExp(r'[\s,\-]+'))
        .where((token) => token.isNotEmpty)
        .expand((token) => token.split(''));
    final punches = <Punch>[];
    for (final symbol in symbols) {
      final punch = fromCode(symbol);
      if (punch == null) return null;
      punches.add(punch);
    }
    return punches.isEmpty ? null : punches;
  }
}
