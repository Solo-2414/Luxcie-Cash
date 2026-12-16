import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/app/theme/app_theme.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/widgets/balance_card.dart';
import 'package:luxcie/core/widgets/empty_state.dart';
import 'package:luxcie/core/widgets/ledger_list_row.dart';
import 'package:luxcie/core/widgets/section_header.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart' as domain;
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:material_ui/material_ui.dart';

// TODO-temporary: Debug-only component gallery. All values are local samples.
class ThemePreviewScreen extends StatefulWidget {
  const ThemePreviewScreen({super.key});

  @override
  State<ThemePreviewScreen> createState() => _ThemePreviewScreenState();
}

class _ThemePreviewScreenState extends State<ThemePreviewScreen> {
  ThemeMode _mode = ThemeMode.system;
  bool _empty = false;

  @override
  Widget build(BuildContext context) {
    final theme = switch (_mode) {
      ThemeMode.system => Theme.of(context),
      ThemeMode.light => AppTheme.light,
      ThemeMode.dark => AppTheme.dark,
    };
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Theme preview')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ModePicker(
                  mode: _mode,
                  onChanged: (mode) => setState(() => _mode = mode),
                ),
                const SizedBox(height: AppSpacing.lg),
                BalanceCard(
                  balance: _empty
                      ? Money.zero
                      : const Money.fromCentavos(4825075),
                ),
                const SizedBox(height: AppSpacing.md),
                SectionHeader(
                  'Wallets',
                  action: _empty
                      ? null
                      : TextButton(
                          onPressed: () => setState(() => _empty = true),
                          child: const Text('Show empty'),
                        ),
                ),
                if (_empty)
                  Card(
                    child: EmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      message: 'No wallets yet.',
                      actionLabel: 'Show examples',
                      onAction: () => setState(() => _empty = false),
                    ),
                  )
                else ...[
                  const _SampleWallets(),
                  const SizedBox(height: AppSpacing.lg),
                  const _SampleTransactions(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.mode, required this.onChanged});
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelSize = theme.textTheme.labelMedium!.fontSize!;
        final vertical =
            MediaQuery.textScalerOf(context).scale(labelSize) * 24 >
            constraints.maxWidth;
        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: kMinInteractiveDimension * (vertical ? 3 : 1),
          ),
          child: SegmentedButton<ThemeMode>(
            direction: vertical ? Axis.vertical : Axis.horizontal,
            style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              textStyle: theme.textTheme.labelMedium,
              side: BorderSide(color: theme.colorScheme.outline),
              backgroundColor: theme.colorScheme.surface,
              selectedBackgroundColor: theme.accentSoft,
              selectedForegroundColor: theme.colorScheme.onSecondaryContainer,
              foregroundColor: theme.colorScheme.onSurfaceVariant,
            ),
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.phone_android_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (selection) => onChanged(selection.single),
          ),
        );
      },
    );
  }
}

class _SampleWallets extends StatelessWidget {
  const _SampleWallets();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        child: Column(
          children: [
            LedgerListRow(
              icon: Icons.account_balance_outlined,
              title: 'Household',
              subtitle: 'Bank',
              amount: Money.fromCentavos(4500000),
              visibility: domain.Visibility.shared,
            ),
            LedgerListRow(
              icon: Icons.payments_outlined,
              title: 'Pocket money',
              subtitle: 'Cash',
              amount: Money.fromCentavos(325075),
              visibility: domain.Visibility.private,
            ),
            LedgerListRow(
              icon: Icons.phone_android_outlined,
              title: 'Travel',
              subtitle: 'E-wallet',
              amount: Money.zero,
              visibility: domain.Visibility.private,
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleTransactions extends StatefulWidget {
  const _SampleTransactions();

  @override
  State<_SampleTransactions> createState() => _SampleTransactionsState();
}

class _SampleTransactionsState extends State<_SampleTransactions> {
  static const _rows = [
    LedgerListRow(
      icon: Icons.shopping_basket_outlined,
      title: 'Groceries',
      subtitle: 'Household',
      amount: Money.fromCentavos(123450),
      type: TransactionType.expense,
    ),
    LedgerListRow(
      icon: Icons.work_outline,
      title: 'Salary',
      subtitle: 'Household',
      amount: Money.fromCentavos(2500000),
      type: TransactionType.income,
    ),
  ];
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final rows = _rows.where((row) => row.title.toLowerCase().contains(query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Transactions'),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search',
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ...rows,
        if (rows.isEmpty)
          EmptyState(
            icon: Icons.search_off,
            message: 'No matching examples.',
            actionLabel: 'Clear search',
            onAction: () => setState(_search.clear),
          ),
      ],
    );
  }
}
