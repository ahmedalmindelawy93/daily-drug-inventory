import 'package:daily_drug_inventory/utils/formatting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dayKey', () {
    test('pads month and day', () {
      expect(dayKey(DateTime(2026, 12, 7)), '2026-12-07');
      expect(dayKey(DateTime(2026, 1, 3)), '2026-01-03');
    });

    test('keys sort chronologically as strings', () {
      final List<String> keys = <String>[
        dayKey(DateTime(2027, 1, 1)),
        dayKey(DateTime(2026, 12, 31)),
        dayKey(DateTime(2026, 2, 9)),
      ]..sort();
      expect(keys, <String>['2026-02-09', '2026-12-31', '2027-01-01']);
    });
  });

  group('display formatting', () {
    test('formatDate and formatTime use an LTR mark and Latin digits', () {
      expect(formatDate(DateTime(2026, 12, 7)), '‎2026/12/07');
      expect(formatTime(DateTime(2026, 12, 7, 9, 5)), '‎09:05');
    });

    test('signedNumber shows an explicit plus for positives', () {
      expect(signedNumber(5), '‎+5');
      expect(signedNumber(-3), '‎-3');
      expect(signedNumber(0), '‎0');
    });

    test('plainNumber wraps with an LTR mark', () {
      expect(plainNumber(42), '‎42');
    });
  });

  group('parseIntLoose', () {
    test('parses Latin digits', () {
      expect(parseIntLoose('12'), 12);
      expect(parseIntLoose('  7 '), 7);
      expect(parseIntLoose('0'), 0);
    });

    test('parses Arabic-Indic and Persian digits', () {
      expect(parseIntLoose('٣٤'), 34);
      expect(parseIntLoose('۱۲۳'), 123);
    });

    test('rejects invalid input', () {
      expect(parseIntLoose(''), isNull);
      expect(parseIntLoose('abc'), isNull);
      expect(parseIntLoose('12.5'), isNull);
    });

    test('keeps the sign so callers can reject negatives', () {
      expect(parseIntLoose('-5'), -5);
    });
  });
}
