import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_text_styles.dart';
import 'package:luxcie/app/theme/app_theme.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:material_ui/material_ui.dart';

/// Balances are signed. Transaction amounts are positive magnitudes.
class AmountText extends StatelessWidget {
  const AmountText(this.amount, {super.key, this.type, this.style});

  final Money amount;
  final TransactionType? type;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final income = type == TransactionType.income;
    final prefix = amount <= Money.zero || type == null
        ? ''
        : (income ? '+' : '-');
    final text = '$prefix${amount.format()}';
    final base = style ?? theme.textTheme.titleMedium!;
    return AnimatedSwitcher(
      duration: AppTheme.motion,
      switchInCurve: Curves.easeOut,
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.end,
        style: base.copyWith(
          color: income ? theme.colors.income : base.color,
          fontFeatures: AppTextStyles.digits,
        ),
      ),
    );
  }
}
