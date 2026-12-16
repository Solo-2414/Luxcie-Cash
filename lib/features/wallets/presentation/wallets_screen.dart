import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/widgets/empty_state.dart';
import 'package:luxcie/core/widgets/ledger_list_row.dart';
import 'package:luxcie/core/widgets/section_header.dart';
import 'package:luxcie/features/transactions/presentation/add_transaction_button.dart';
import 'package:luxcie/features/wallets/application/wallet_providers.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:material_ui/material_ui.dart';

extension WalletKindLabel on WalletKind? {
  String get label => switch (this) {
    WalletKind.cash => 'Cash',
    WalletKind.bank => 'Bank',
    WalletKind.ewallet => 'E-wallet',
    null => 'Other',
  };
}

class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      floatingActionButton: const AddTransactionButton(),
      appBar: AppBar(title: const Text('Wallets')),
      body: SafeArea(
        child: ref
            .watch(walletsProvider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  message: error is MoneyOverflowFailure
                      ? 'A balance exceeds the supported range.'
                      : 'Could not load wallets.',
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(walletsProvider),
                ),
              ),
              data: (rows) => _WalletList(rows),
            ),
      ),
    );
  }
}

class _WalletList extends StatelessWidget {
  const _WalletList(this.rows);
  final List<WalletWithBalance> rows;

  @override
  Widget build(BuildContext context) {
    final active = rows.where((row) => !row.wallet.isArchived);
    final archived = rows.where((row) => row.wallet.isArchived);
    void create() => context.push<void>('/wallets/new');
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screen).copyWith(
        bottom: kMinInteractiveDimension + AppSpacing.xl + AppSpacing.screen,
      ),
      children: [
        if (active.isEmpty)
          EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            message: archived.isEmpty
                ? 'Create your first wallet to start tracking money.'
                : 'You have no active wallets.',
            actionLabel: 'Create wallet',
            onAction: create,
          )
        else ...[
          const SectionHeader('Active'),
          const SizedBox(height: AppSpacing.sm),
          _WalletGroup(active),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: create,
            icon: const Icon(Icons.add),
            label: const Text('Create wallet'),
          ),
        ],
        if (archived.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader('Archived'),
          const SizedBox(height: AppSpacing.sm),
          _WalletGroup(archived),
        ],
      ],
    );
  }
}

class _WalletGroup extends StatelessWidget {
  const _WalletGroup(this.rows);
  final Iterable<WalletWithBalance> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        child: Column(
          children: [
            for (final row in rows)
              LedgerListRow(
                icon: switch (row.wallet.kind) {
                  WalletKind.cash => Icons.payments_outlined,
                  WalletKind.bank => Icons.account_balance_outlined,
                  WalletKind.ewallet => Icons.phone_android_outlined,
                  null => Icons.account_balance_wallet_outlined,
                },
                title: row.wallet.name,
                subtitle: row.wallet.kind.label,
                amount: row.balance,
                visibility: row.wallet.visibility,
                onTap: () => context.push<void>('/wallets/${row.wallet.id}'),
              ),
          ],
        ),
      ),
    );
  }
}
