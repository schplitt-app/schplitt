import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';

/// Spaces in formatted amounts are non-breaking.
String plain(String text) => text.replaceAll('\u00A0', ' ');

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de');
    await initializeDateFormatting('en');
  });

  group('formatMoney', () {
    test('shows minor units with the currency in the locale', () {
      expect(plain(formatMoney(4250, 'EUR', 2, 'de')), '42,50 €');
      expect(formatMoney(4250, 'EUR', 2, 'en'), '€42.50');
      expect(formatMoney(1500, 'JPY', 0, 'en'), '¥1,500');
      expect(formatMoney(5, 'EUR', 2, 'en'), '€0.05');
      expect(formatMoney(-125, 'EUR', 2, 'en'), '-€1.25');
      expect(plain(formatMoney(-5, 'EUR', 2, 'de')), '-0,05 €');
      expect(plain(formatMoney(123456, 'KWD', 3, 'de')), '123,456 KWD');
    });

    test('stays exact for the largest amounts', () {
      expect(formatMoney(999999999999, 'EUR', 2, 'en'), '€9,999,999,999.99');
      expect(
        plain(formatMoney(123456789012345, 'EUR', 2, 'de')),
        '1.234.567.890.123,45 €',
      );
    });
  });

  group('dayLabel', () {
    test('names the day, with the year only when it is not this one', () {
      expect(
        dayLabel('2026-11-08', 'de', currentYear: 2026),
        'Sonntag, 8. November',
      );
      expect(
        dayLabel('2025-11-08', 'de', currentYear: 2026),
        'Samstag, 8. November 2025',
      );
      expect(
        dayLabel('2026-11-08', 'en', currentYear: 2026),
        'Sunday, November 8',
      );
    });
  });
}
