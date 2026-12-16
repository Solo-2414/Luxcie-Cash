import 'package:luxcie/core/money/money.dart';
import 'package:material_ui/material_ui.dart';

/// A peso amount saved as [Money] after the enclosing form validates.
/// Set [requirePositive] for amounts that must be strictly greater than zero.
class MoneyInput extends StatelessWidget {
  const MoneyInput({
    super.key,
    required this.label,
    required this.onSaved,
    this.initialValue,
    this.enabled = true,
    this.allowNegative = false,
    this.requirePositive = false,
  }) : assert(!allowNegative || !requirePositive);

  final String label;
  final ValueChanged<Money> onSaved;
  final Money? initialValue;
  final bool enabled;
  final bool allowNegative;
  final bool requirePositive;

  static final _extraDecimals = RegExp(r'\.[0-9]{3,}$');

  String? _validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter an amount.';
    try {
      final amount = Money.parse(text);
      if (requirePositive && amount <= Money.zero) {
        return 'Enter an amount greater than zero.';
      }
      if (!allowNegative && amount.isNegative) {
        return 'Negative amounts are not allowed.';
      }
      return null;
    } on FormatException {
      return _extraDecimals.hasMatch(text)
          ? 'Use at most two decimal places.'
          : 'Enter a valid amount, such as 1,234.50.';
    } on RangeError {
      return 'Amount exceeds the supported range.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      enabled: enabled,
      initialValue: initialValue?.format(symbol: ''),
      keyboardType: TextInputType.numberWithOptions(
        decimal: true,
        signed: allowNegative,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '₱ ',
        errorMaxLines: 3,
      ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: _validate,
      // Form.validate announces on submit. Expose changes while typing too.
      errorBuilder: (context, message) => Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.error),
        ),
      ),
      onSaved: (text) => onSaved(Money.parse(text!)),
    );
  }
}
