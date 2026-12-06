// Formatting helpers. Numbers are rendered with Latin digits, wrapped with a
// left-to-right mark so signs and separators do not get reordered inside
// right-to-left Arabic text.

const String _lrm = '‎';

String _two(int value) => value.toString().padLeft(2, '0');

/// Sortable day key used in the database, e.g. `2026-12-07`.
String dayKey(DateTime date) {
  final String year = date.year.toString().padLeft(4, '0');
  return '$year-${_two(date.month)}-${_two(date.day)}';
}

String formatDate(DateTime date) =>
    '$_lrm${date.year}/${_two(date.month)}/${_two(date.day)}';

String formatTime(DateTime date) =>
    '$_lrm${_two(date.hour)}:${_two(date.minute)}';

String plainNumber(int value) => '$_lrm$value';

String signedNumber(int value) => '$_lrm${value > 0 ? '+' : ''}$value';

/// Parses an integer, accepting Latin, Arabic-Indic and Persian digits.
/// Returns null when the text is not a valid integer.
int? parseIntLoose(String input) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in input.trim().runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(rune - 0x0660 + 0x30);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(rune - 0x06F0 + 0x30);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return int.tryParse(buffer.toString());
}
