import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/app/theme/app_text_styles.dart';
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
    this.zeroWhenEmpty = false,
    this.large = false,
  }) : assert(!requirePositive || (!allowNegative && !zeroWhenEmpty));

  final String label;
  final ValueChanged<Money> onSaved;
  final Money? initialValue;
  final bool enabled;
  final bool allowNegative;
  final bool requirePositive;
  final bool zeroWhenEmpty;
  final bool large;

  static final _extraDecimals = RegExp(r'\.[0-9]{3,}$');
  static final _trailingPoint = RegExp(r'[0-9]\.$');
  static final _groupedNumber = RegExp(r'^-?₱?[0-9,]+(?:\.[0-9]+)?$');

  String? _validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return zeroWhenEmpty ? null : 'Enter an amount.';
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
      if (_extraDecimals.hasMatch(text)) {
        return 'Use at most two decimal places.';
      }
      if (_trailingPoint.hasMatch(text)) {
        return 'Add digits after the decimal point.';
      }
      if (text.contains(',') && _groupedNumber.hasMatch(text)) {
        return 'Group digits in threes, as in 1,234.50.';
      }
      return 'Enter a valid amount, such as 1,234.50.';
    } on RangeError {
      return 'Amount exceeds the supported range.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      enabled: enabled,
      style: large
          ? Theme.of(context).textTheme.displayMedium
                ?.copyWith(fontFeatures: AppTextStyles.digits)
          : null,
      initialValue: initialValue?.format(symbol: ''),
      keyboardType: TextInputType.numberWithOptions(
        decimal: true,
        signed: allowNegative,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: zeroWhenEmpty || large ? Money.zero.format(symbol: '') : null,
        floatingLabelBehavior: zeroWhenEmpty || large
            ? FloatingLabelBehavior.always
            : null,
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
      onSaved: (text) => onSaved(
        zeroWhenEmpty && text!.trim().isEmpty ? Money.zero : Money.parse(text!),
      ),
    );
  }
}
