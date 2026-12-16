import 'package:drift/drift.dart' show Value;
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/data/local/app_database.dart' as db;
import 'package:luxcie/data/repositories/scoped_repository.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction.dart';
import 'package:luxcie/features/transactions/domain/transaction_repository.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

final class DriftTransactionRepository extends ScopedRepository
    implements TransactionRepository {
  DriftTransactionRepository(super.db, super.context, super.clock);

  Transaction _model(db.ActiveTransactionsResult row) => Transaction(
    id: row.id,
    spaceId: row.spaceId,
    createdBy: row.createdBy,
    walletId: row.walletId,
    categoryId: row.categoryId,
    categoryName: row.categoryName,
    amount: Money.fromCentavos(row.amountCentavos),
    type: TransactionType.values.byName(row.type),
    date: row.transactionDate,
    note: row.note,
    paidBy: row.paidBy,
    visibilityOverride: row.visibilityOverride == null
        ? null
        : Visibility.private,
    effectiveVisibility: Visibility.values.byName(row.effectiveVisibility),
  );

  static void _checkDate(String day) {
    final parsed = DateTime.tryParse('${day}T00:00:00Z');
    if (day.length != 10 ||
        parsed == null ||
        !parsed.toIso8601String().startsWith('${day}T')) {
      throw const ValidationFailure('Expected a valid YYYY-MM-DD date.');
    }
  }

  @override
  Stream<List<Transaction>> watchTransactions({
    String? walletId,
    String? from,
    String? to,
    int? limit,
  }) async* {
    if (from != null) _checkDate(from);
    if (to != null) _checkDate(to);
    if (from != null && to != null && from.compareTo(to) > 0) {
      throw const ValidationFailure('The end date precedes the start date.');
    }
    if (limit != null && limit < 1) {
      throw const ValidationFailure('The limit must be positive.');
    }
    yield* watchLocal(
      dao
          .transactions(walletId: walletId, from: from, to: to, limit: limit)
          .map(_model)
          .watch(),
    );
  }

  @override
  Stream<Transaction?> watchTransaction(String id) =>
      watchLocal(dao.transactions(id: id).map(_model).watchSingleOrNull());

  @override
  Future<Transaction> getById(String id) => readLocal(
    () async =>
        _model(requireRow(await dao.transactions(id: id).getSingleOrNull())),
  );

  @override
  Future<Transaction> create(TransactionDraft draft) => _save(null, draft);

  @override
  Future<Transaction> update(String id, TransactionDraft draft) =>
      _save(id, draft);

  Future<Transaction> _save(String? id, TransactionDraft draft) => write((
    role,
    now,
  ) async {
    final original = id == null ? null : await getById(id);
    if (original != null) {
      authorize(
        role,
        original.effectiveVisibility,
        creator: original.createdBy,
      );
    }
    final wallet = requireRow(
      await dao.wallet(draft.walletId).getSingleOrNull(),
    );
    if (draft.visibilityOverride == Visibility.shared) {
      throw const ValidationFailure('Only a private override is allowed.');
    }
    final visibility =
        draft.visibilityOverride ?? Visibility.values.byName(wallet.visibility);
    authorize(role, visibility, creator: original?.createdBy);

    if (wallet.archivedAt != null && original?.walletId != wallet.id) {
      throw const ArchivedWalletFailure();
    }
    if (draft.amount <= Money.zero) {
      throw const ValidationFailure('The amount must be positive.');
    }
    _checkDate(draft.date);
    // A retained category can be soft-deleted. New assignments must be active.
    final categoryType =
        original != null && original.categoryId == draft.categoryId
        ? original.type.name
        : requireRow(
            await dao.categories(id: draft.categoryId).getSingleOrNull(),
          ).type;
    if (categoryType != draft.type.name) {
      throw const ValidationFailure(
        'The category does not match the transaction type.',
      );
    }
    final payer = draft.paidBy ?? original?.paidBy ?? userId;
    if (await dao.role(memberId: payer) == null) {
      throw const ValidationFailure('The payer must be a member of the Space.');
    }

    final key = id ?? newId();
    final changes = db.TransactionsCompanion(
      walletId: Value(wallet.id),
      categoryId: Value(draft.categoryId),
      amountCentavos: Value(draft.amount.centavos),
      type: Value(draft.type.name),
      transactionDate: Value(draft.date),
      paidBy: Value(payer),
      note: Value(draft.note),
      visibilityOverride: Value(draft.visibilityOverride?.name),
      updatedAt: Value(now),
      updatedBy: Value(userId),
    );
    if (id == null) {
      await dao.insertTransaction(
        changes.copyWith(
          id: Value(key),
          spaceId: Value(spaceId),
          createdAt: Value(now),
          createdBy: Value(userId),
        ),
      );
    } else {
      await dao.changeTransaction(id, changes);
    }
    return getById(key);
  });

  @override
  Future<void> restore(String id) => write((role, now) async {
    final row = requireRow(await dao.deletedByMe(id));
    final wallet = requireRow(await dao.wallet(row.walletId).getSingleOrNull());
    authorize(
      role,
      Visibility.values.byName(row.visibilityOverride ?? wallet.visibility),
      creator: row.createdBy,
      deleting: true,
    );
    if (await dao.restoreTransaction(id, now) != 1) {
      throw const NotFoundFailure();
    }
  });

  @override
  Future<void> delete(String id) => write((role, now) async {
    final original = await getById(id);
    authorize(
      role,
      original.effectiveVisibility,
      creator: original.createdBy,
      deleting: true,
    );
    await dao.changeTransaction(
      id,
      db.TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        updatedBy: Value(userId),
      ),
    );
  });
}
