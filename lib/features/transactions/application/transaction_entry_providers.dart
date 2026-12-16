import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/features/categories/application/category_repository_provider.dart';
import 'package:luxcie/features/categories/domain/category.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';
import 'package:luxcie/features/transactions/application/transaction_repository_provider.dart';
import 'package:luxcie/features/transactions/domain/transaction.dart';
import 'package:luxcie/features/transactions/domain/transaction_repository.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

final entryCategoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, TransactionType>(
      (ref, type) => ref
          .watch(categoryRepositoryProvider.future)
          .asStream()
          .asyncExpand((repo) => repo.watchCategories(type: type)),
    );

// Load a snapshot once per edit so a refresh cannot overwrite unsaved input.
final entryTransactionProvider = FutureProvider.autoDispose
    .family<Transaction, String>(
      (ref, id) => ref
          .watch(transactionRepositoryProvider.future)
          .then((repo) => repo.getById(id)),
    );

typedef EntryDefaults = ({String? walletId, TransactionType type});

final entryDefaultsProvider = NotifierProvider<EntrySession, EntryDefaults>(
  EntrySession.new,
);

class EntrySession extends Notifier<EntryDefaults> {
  @override
  EntryDefaults build() {
    ref.watch(
      localContextProvider.select(
        (value) => (value.value?.user.id, value.value?.space.id),
      ),
    );
    return (walletId: null, type: TransactionType.expense);
  }

  void remember(Transaction saved) {
    state = (walletId: saved.walletId, type: saved.type);
  }
}

final entryActionsProvider = Provider.autoDispose(
  (ref) => ref.watch(transactionRepositoryProvider).whenData(EntryActions.new),
);

final class EntryActions {
  const EntryActions(this._repo);
  final TransactionRepository _repo;

  Future<Transaction> save(String? id, TransactionDraft draft) =>
      id == null ? _repo.create(draft) : _repo.update(id, draft);
  Future<void> delete(String id) => _repo.delete(id);
  Future<void> restore(String id) => _repo.restore(id);
}

String entryFailure(Object error) => switch (error) {
  ValidationFailure(:final message) => message,
  PermissionDeniedFailure() => 'You don’t have permission to make this change.',
  ArchivedWalletFailure() => 'This wallet was archived. Choose another wallet.',
  NotFoundFailure() =>
    'This transaction, wallet or category is no longer available.',
  MoneyOverflowFailure() => 'A balance exceeds the supported range.',
  _ => 'Could not access your local data. Please try again.',
};
