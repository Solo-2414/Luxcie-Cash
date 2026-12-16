import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/features/transactions/presentation/add_transaction_button.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Scaffold(
      floatingActionButton: const AddTransactionButton(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Luxcie', style: typography.headlineMedium),
                Semantics(
                  header: true,
                  child: Text('Home', style: typography.titleMedium),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  onPressed: () => context.push<void>('/wallets'),
                  label: const Text('Wallets'),
                ),
                // TODO-temporary: Remove this debug link after design review.
                if (kDebugMode) ...[
                  const SizedBox(height: AppSpacing.lg),
                  TextButton(
                    onPressed: () => context.push<void>('/preview'),
                    child: const Text(
                      'Theme preview',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
