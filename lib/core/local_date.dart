/// Data do calendário local, sem hora nem fuso.
///
/// Uma coleta é identificada pela data em que foi feita. Usar `DateTime` aqui
/// faria a coleta da noite cair no dia seguinte em UTC.
final class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  LocalDate.of(DateTime moment)
    : year = moment.year,
      month = moment.month,
      day = moment.day;

  final int year;
  final int month;
  final int day;

  static const _months = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun', //
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ];

  /// Lê `2026-12-14`. Texto fora do formato vira `null`.
  static LocalDate? tryParse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) return null;
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    return month < 1 || month > 12 || day < 1 || day > 31
        ? null
        : LocalDate(int.parse(match[1]!), month, day);
  }

  /// `2026-12-14`
  String get iso =>
      '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  /// `14 dez`
  String get dayAndMonth => '${_two(day)} ${_months[month - 1]}';

  /// `14 dez 2026`
  String get full => '$dayAndMonth $year';

  static String _two(int value) => value.toString().padLeft(2, '0');

  @override
  int compareTo(LocalDate other) => iso.compareTo(other.iso);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}

/// `08:49`
String clockTime(DateTime moment) =>
    '${moment.hour.toString().padLeft(2, '0')}:'
    '${moment.minute.toString().padLeft(2, '0')}';
