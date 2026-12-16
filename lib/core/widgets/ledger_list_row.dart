import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/widgets/amount_text.dart';
import 'package:luxcie/core/widgets/visibility_icon.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart' as domain;
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:material_ui/material_ui.dart';

class LedgerListRow extends StatelessWidget {
  const LedgerListRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.type,
    this.visibility,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Money amount;
  final TransactionType? type;
  final domain.Visibility? visibility;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.accentSoft,
              foregroundColor: theme.colorScheme.primary,
              child: Icon(icon, size: 20),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OverflowBar(
                spacing: AppSpacing.sm,
                overflowSpacing: AppSpacing.xxs,
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.start,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.xxs,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          if (visibility case final value?)
                            VisibilityIcon(value),
                        ],
                      ),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                  AmountText(amount, type: type),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
