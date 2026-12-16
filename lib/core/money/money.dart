/// An immutable amount stored as signed 64-bit integer centavos.
///
/// [parse] trims surrounding whitespace and accepts an optional minus sign
/// followed by an optional peso symbol. Internal spaces and plus signs are
/// invalid. Use plain digits or groups of three digits after the first
/// one to three digits when using commas, as in "1,234.50".
///
/// A decimal point requires one or two digits after it. The whole part
/// may be omitted, so ".50" and "0.5" both mean 50 centavos. Blank input,
/// "12.", "1,23,4" and extra decimal places throw [FormatException].
/// Parsing and arithmetic throw [RangeError] on overflow.
final class Money implements Comparable<Money> {
  const Money.fromCentavos(this.centavos);

  static const zero = Money.fromCentavos(0);
  final int centavos;

  static final _amount = RegExp(
    r'^(-?)₱?([0-9]{1,3}(?:,[0-9]{3})+|[0-9]*)(?:\.([0-9]{1,2}))?$',
  );

  factory Money.parse(String input) {
    final match = _amount.firstMatch(input.trim());
    if (match == null || (match[2]!.isEmpty && match[3] == null)) {
      throw FormatException('Invalid money amount', input);
    }
    final sign = match[1]!;
    final whole = match[2]!.replaceAll(',', '');
    final fraction = (match[3] ?? '').padRight(2, '0');
    final value = int.tryParse('$sign$whole$fraction', radix: 10);
    if (value == null) {
      throw RangeError('Amount exceeds signed 64-bit centavos');
    }
    return Money.fromCentavos(value);
  }

  // Widen before arithmetic so native integer overflow cannot wrap silently.
  BigInt get _wide => BigInt.from(centavos);

  static Money _checked(BigInt value) {
    if (!value.isValidInt) {
      throw RangeError('Amount exceeds signed 64-bit centavos');
    }
    return Money.fromCentavos(value.toInt());
  }

  /// Checks the final total, so cancelling entries can appear in any order.
  static Money sum(Iterable<Money> amounts) {
    final total = amounts.fold(
      BigInt.zero,
      (sum, amount) => sum + amount._wide,
    );
    return _checked(total);
  }

  Money operator +(Money other) => _checked(_wide + other._wide);
  Money operator -(Money other) => _checked(_wide - other._wide);
  Money negate() => _checked(-_wide);
  Money abs() => isNegative ? negate() : this;
  bool get isNegative => centavos < 0;

  @override
  int compareTo(Money other) => centavos.compareTo(other.centavos);

  bool operator <(Money other) => centavos < other.centavos;
  bool operator <=(Money other) => centavos <= other.centavos;
  bool operator >(Money other) => centavos > other.centavos;
  bool operator >=(Money other) => centavos >= other.centavos;

  @override
  bool operator ==(Object other) =>
      other is Money && centavos == other.centavos;

  @override
  int get hashCode => centavos.hashCode;

  /// Formats for display only. Changing the symbol leaves the amount unchanged.
  String format({String symbol = '₱'}) {
    final digits = _wide.abs().toString().padLeft(3, '0');
    final decimal = digits.length - 2;
    final result = StringBuffer();
    if (isNegative) result.write('-');
    result.write(symbol);
    for (var i = 0; i < decimal; i++) {
      if (i > 0 && (decimal - i) % 3 == 0) result.write(',');
      result.write(digits[i]);
    }
    result.write('.');
    result.write(digits.substring(decimal));
    return result.toString();
  }
}
