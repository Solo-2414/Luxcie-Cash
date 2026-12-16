import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/core/money/money.dart';

void main() {
  const cent = Money.fromCentavos(1);
  const min = Money.fromCentavos(-9223372036854775808);
  const max = Money.fromCentavos(9223372036854775807);

  group('Money.parse', () {
    test('converts whole and fractional inputs to exact centavos', () {
      const examples = {
        '0': 0,
        '-0.00': 0,
        '1234': 123400,
        '1,234.50': 123450,
        '₱1,234.50': 123450,
        '12.5': 1250,
        '.50': 50,
        '0.5': 50,
        '.01': 1,
        '-.5': -50,
        '-12.50': -1250,
        ' \t-₱12,345,678.09\n': -1234567809,
        '123,000': 12300000,
        '0007.04': 704,
      };
      for (final entry in examples.entries) {
        expect(Money.parse(entry.key).centavos, entry.value, reason: entry.key);
      }
    });

    test(
      'rejects blank, incomplete and malformed amounts without rounding',
      () {
        for (final input in [
          '',
          ' \t\n',
          '-',
          '₱',
          '-₱',
          '.',
          '12.',
          '₱.',
          '1.234',
          '1.000',
          '.001',
          '1.2.3',
          '1 234',
          '₱ 1',
          '- 2',
          '+1',
          '₱-1',
          '--1',
          '1e3',
          '12abc',
          'NaN',
          'Infinity',
          r'$1',
          '12₱',
        ]) {
          expect(
            () => Money.parse(input),
            throwsFormatException,
            reason: input,
          );
        }
      },
    );

    test('requires valid thousands grouping', () {
      for (final input in [
        '1,23,4',
        ',123',
        '1,',
        '1,,000',
        '1234,567',
        '12,34.50',
        '1,2345',
        '1,234,56',
        '1.2,3',
      ]) {
        expect(() => Money.parse(input), throwsFormatException, reason: input);
      }
    });

    test(
      'rejects overflow by one cent on either side and very large inputs',
      () {
        for (final input in [
          '92,233,720,368,547,758.08',
          '-₱92,233,720,368,547,758.09',
          '9' * 100,
        ]) {
          expect(() => Money.parse(input), throwsRangeError, reason: input);
        }
      },
    );
  });

  group('Money.format', () {
    test(
      'groups digits, pads centavos and puts the sign before the symbol',
      () {
        expect(Money.zero.format(), '₱0.00');
        expect(Money.parse('-0.00').format(), '₱0.00');
        expect(cent.format(), '₱0.01');
        expect(Money.parse('999.99').format(), '₱999.99');
        expect(Money.parse('1000').format(), '₱1,000.00');
        expect(Money.parse('1234.5').format(), '₱1,234.50');
        expect(Money.parse('-1234.5').format(), '-₱1,234.50');
      },
    );

    test('accepts a custom or empty symbol', () {
      final amount = Money.parse('-1234.5');
      expect(amount.format(symbol: r'$'), r'-$1,234.50');
      expect(amount.format(symbol: ''), '-1,234.50');
    });

    test('round trips including both signed 64-bit limits', () {
      expect(min.format(), '-₱92,233,720,368,547,758.08');
      expect(max.format(), '₱92,233,720,368,547,758.07');
      for (final amount in [min, cent.negate(), Money.zero, cent, max]) {
        expect(Money.parse(amount.format()), amount);
      }
    });
  });

  group('Money arithmetic', () {
    test('0.1 + 0.2 is exactly 30 centavos', () {
      final total = Money.parse('0.1') + Money.parse('0.2');
      expect(total.centavos, 30);
      expect(total.format(), '₱0.30');
    });

    test('addition and subtraction handle negatives and crossing zero', () {
      final debit = Money.parse('-1.25');
      expect(debit + cent, Money.parse('-1.24'));
      expect(cent - debit, Money.parse('1.26'));
      expect(debit - debit, Money.zero);
      expect(Money.zero - cent, cent.negate());
      expect(min - min, Money.zero);
      expect(max + min, cent.negate());
    });

    test('negate, abs and isNegative handle both signs and zero', () {
      final negative = cent.negate();
      expect(negative.centavos, -1);
      expect(negative.isNegative, isTrue);
      expect(negative.negate(), cent);
      expect(negative.abs(), cent);
      expect(cent.abs(), cent);
      expect(cent.isNegative, isFalse);
      expect(Money.zero.negate(), Money.zero);
      expect(Money.zero.abs(), Money.zero);
      expect(Money.zero.isNegative, isFalse);
    });

    test('overflow never wraps or saturates', () {
      expect(() => max + cent, throwsRangeError);
      expect(() => min + cent.negate(), throwsRangeError);
      expect(() => min - cent, throwsRangeError);
      expect(() => max - cent.negate(), throwsRangeError);
      expect(() => Money.zero - min, throwsRangeError);
      expect(min.negate, throwsRangeError);
      expect(min.abs, throwsRangeError);
    });

    test('sum handles empty lists, mixed signs and out-of-range totals', () {
      expect(Money.sum([]), Money.zero);
      expect(Money.sum([cent, cent, cent.negate()]), cent);
      expect(Money.sum([max, cent, cent.negate()]), max);
      expect(() => Money.sum([max, cent]), throwsRangeError);
      expect(() => Money.sum([min, cent.negate()]), throwsRangeError);
    });
  });

  test('comparison, sorting and equality use centavos', () {
    final same = Money.parse('0.01');
    expect(same, cent);
    expect(same.hashCode, cent.hashCode);
    expect(same.compareTo(cent), 0);
    expect(min < max, isTrue);
    expect(cent <= same, isTrue);
    expect(cent >= same, isTrue);
    expect(cent > Money.zero, isTrue);
    final amounts = [max, Money.zero, min, cent]..sort();
    expect(amounts, [min, Money.zero, cent, max]);
  });
}
