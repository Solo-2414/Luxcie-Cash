import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/features/transactions/application/transaction_entry_providers.dart';
import 'package:material_ui/material_ui.dart';

enum EntryChange { added, updated, deleted }

typedef EntryResult = ({String id, EntryChange change});

class AddTransactionButton extends ConsumerWidget {
  const AddTransactionButton({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, [String? id]) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    final result = await context.push<EntryResult>(
      id == null ? '/transactions/new' : '/transactions/$id/edit',
    );
    if (result == null || !context.mounted) return;
    final deleted = result.change == EntryChange.deleted;
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 6),
        content: Text(switch (result.change) {
          EntryChange.added => 'Transaction saved',
          EntryChange.updated => 'Transaction updated',
          EntryChange.deleted => 'Transaction deleted',
        }),
        action: SnackBarAction(
          label: deleted ? 'Undo' : 'Edit',
          onPressed: () async {
            if (!context.mounted) return;
            if (!deleted) return _open(context, ref, result.id);
            try {
              final actions = ref.read(entryActionsProvider).value;
              if (actions == null) throw const StorageFailure();
              await actions.restore(result.id);
              if (context.mounted) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Transaction restored')),
                );
              }
            } on RepositoryFailure catch (error) {
              if (context.mounted) {
                messenger.showSnackBar(
                  SnackBar(content: Text(entryFailure(error))),
                );
              }
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      tooltip: 'Add transaction',
      onPressed: () => _open(context, ref),
      child: const Icon(Icons.add),
    );
  }
}
