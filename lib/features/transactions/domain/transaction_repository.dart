import 'package:luxcie/features/transactions/domain/transaction.dart';

abstract interface class TransactionRepository {
  /// Inclusive YYYY-MM-DD bounds. Newest first, with ties resolved by ID.
  Stream<List<Transaction>> watchTransactions({
    String? walletId,
    String? from,
    String? to,
    int? limit,
  });
  Stream<Transaction?> watchTransaction(String id);
  Future<Transaction> getById(String id);
  Future<Transaction> create(TransactionDraft draft);
  Future<Transaction> update(String id, TransactionDraft draft);
  Future<void> delete(String id);

  /// Undo the current user's soft deletion, subject to current permissions.
  Future<void> restore(String id);
}
