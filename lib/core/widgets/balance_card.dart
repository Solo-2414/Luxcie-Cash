import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_radius.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/widgets/amount_text.dart';
import 'package:material_ui/material_ui.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.balance,
    this.label = 'Total balance',
  });

  final Money balance;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = theme.colors.onBalance;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: theme.colors.balanceGradient,
        borderRadius: AppRadius.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                Icon(Icons.account_balance_wallet_outlined, color: foreground),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AmountText(
                balance,
                style: theme.textTheme.displayMedium!.copyWith(
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
