import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/entries/domain/conversion.dart';

// The same cases as the web app's money.test.ts, so both read amounts and
// convert them alike.
void main() {
  group('amountInput', () {
    test('writes the amount for editing in the locale', () {
      expect(amountInput(4250, 2, 'de'), '42,50');
      expect(amountInput(7, 2, 'en'), '0.07');
      expect(amountInput(1500, 0, 'de'), '1500');
    });
  });

  group('parseAmount', () {
    test('reads decimals with a comma or a point', () {
      expect(parseAmount('42,5', 2, 'de'), 4250);
      expect(parseAmount('42.50', 2, 'de'), 4250);
      expect(parseAmount(' 42 ', 2, 'en'), 4200);
      expect(parseAmount(',5', 2, 'de'), 50);
      expect(parseAmount('1500', 0, 'de'), 1500);
    });

    test('takes grouped digits', () {
      expect(parseAmount('1.234,56', 2, 'de'), 123456);
      expect(parseAmount('1,234.56', 2, 'en'), 123456);
      expect(parseAmount('1.000', 2, 'de'), 100000);
      expect(parseAmount('1,000', 2, 'en'), 100000);
      expect(parseAmount('1.000.000', 2, 'en'), 100000000);
      expect(parseAmount('1 000,50', 2, 'de'), 100050);
      expect(parseAmount('1\u00A0000,50', 2, 'de'), 100050);
      expect(parseAmount('1\u202F000,50', 2, 'de'), 100050);
    });

    test('refuses grouping that is no groups of three', () {
      for (final input in ['1.000.00', '1.5.0', '1,23.45', '12345.678,9']) {
        expect(parseAmount(input, 2, 'en'), isNull, reason: input);
      }
      expect(parseAmount('1.23,45', 2, 'de'), isNull);
      expect(parseAmount('12.345.678,9', 2, 'de'), 1234567890);
    });

    test('reads a lone mark before three digits as decimals where it is '
        'not grouping', () {
      expect(parseAmount('1.000', 2, 'en'), 100);
      expect(parseAmount('1,500', 3, 'de'), 1500);
    });

    test('refuses what is not an amount the server takes', () {
      for (final input in [
        '',
        ' ',
        'abc',
        '-5',
        '1e3',
        '0',
        '0,00',
        '1.2.3,4,5',
        '.',
        '99999999999999999999999',
      ]) {
        expect(parseAmount(input, 2, 'en'), isNull, reason: input);
      }
      expect(parseAmount('1,5', 0, 'de'), isNull);
      expect(parseAmount('10000000000', 2, 'de'), maxAmount);
      expect(parseAmount('10000000000,01', 2, 'de'), isNull);
    });
  });

  group('parseRate', () {
    test('normalises rates as the server writes them', () {
      expect(parseRate('0.9234'), '0.9234');
      expect(parseRate(' 0,9234 '), '0.9234');
      expect(parseRate('1.50'), '1.5');
      expect(parseRate('007'), '7');
      expect(parseRate('.5'), isNull);
      expect(parseRate('0.0000000001'), '0.0000000001');
    });

    test('refuses rates out of range', () {
      for (final input in [
        '',
        '0',
        '0.000',
        '-1',
        '1e2',
        '1.2.3',
        '0.00000000001',
        '12345678901',
      ]) {
        expect(parseRate(input), isNull, reason: input);
      }
    });

    test('writes rates for the locale', () {
      expect(rateInput('0.9234', 'de'), '0,9234');
      expect(rateInput('0.9234', 'en'), '0.9234');
    });
  });

  group('convert', () {
    test('rounds half away from zero', () {
      expect(convert(10000, '0.9234', 2, 2), 9234);
      expect(convert(5, '0.5', 2, 2), 3);
      expect(convert(5, '0.49', 2, 2), 2);
      expect(convert(7, '1', 2, 2), 7);
    });

    test('handles currencies with other decimals', () {
      expect(convert(1500, '0.0061', 0, 2), 915);
      expect(convert(1000, '163.25', 2, 0), 1633);
    });

    test('stays exact for the largest amounts and rates', () {
      expect(convert(maxAmount, '0.0000000001', 2, 2), 100);
      expect(convert(maxAmount, '1.2345678901', 2, 3), 12345678901000);
    });
  });

  group('largestRemainder', () {
    const a = '00000000-0000-7000-8000-00000000000a';
    const b = '00000000-0000-7000-8000-00000000000b';
    const c = '00000000-0000-7000-8000-00000000000c';

    test('hands leftover units to the lower member IDs on a tie', () {
      expect(largestRemainder(100, [(c, 1), (a, 1), (b, 1)]), [33, 34, 33]);
    });

    test('hands leftover units to the largest remainders first', () {
      expect(largestRemainder(1000, [(a, 1), (b, 2), (c, 3)]), [167, 333, 500]);
    });

    test('stays exact beyond 64-bit products', () {
      final shares = largestRemainder(maxAmount, [
        (a, 3333),
        (b, 3333),
        (c, 3334),
      ]);
      expect(shares, [333300000000, 333300000000, 333400000000]);
      expect(shares.reduce((x, y) => x + y), maxAmount);
      // Amounts as weights, as when converting shares.
      expect(largestRemainder(maxAmount - 1, [(a, maxAmount - 1)]), [
        maxAmount - 1,
      ]);
    });

    test('gives nothing when all weights are zero', () {
      expect(largestRemainder(0, [(a, 0)]), [0]);
    });

    test('converts shares so they add up to the converted total', () {
      // 100.00 CHF among three at 1.0712: 107.12 EUR.
      final base = convert(10000, '1.0712', 2, 2);
      final shares = convertShares({a: 3334, b: 3333, c: 3333}, base);
      expect(base, 10712);
      expect(shares, {a: 3572, b: 3570, c: 3570});
      expect(shares.values.reduce((x, y) => x + y), base);
    });
  });
}
