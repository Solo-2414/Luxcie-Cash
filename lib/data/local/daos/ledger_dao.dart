import 'package:drift/drift.dart';
import 'package:luxcie/data/local/app_database.dart';

final class LocalContextDao extends DatabaseAccessor<AppDatabase> {
  LocalContextDao(super.attachedDatabase);

  Stream<List<LocalContextResult>> watchContext() => db.localContext().watch();
}

/// All lookups use the same Space and actor, including lookups for mutations.
final class LedgerDao extends DatabaseAccessor<AppDatabase> {
  LedgerDao(super.attachedDatabase, this.spaceId, this.userId);

  final String spaceId;
  final String userId;

  Future<String?> role({String? memberId}) =>
      db.membership(spaceId, memberId ?? userId).getSingleOrNull();

  Selectable<Wallet> wallet(String id) => db.visibleWallet(spaceId, userId, id);

  Selectable<WalletBalancesResult> balances({
    String? id,
    bool includeArchived = false,
  }) => db.walletBalances(userId, spaceId, includeArchived, id);

  Selectable<Category> categories({String? id, String? type}) =>
      db.visibleCategories(spaceId, userId, id, type);

  Selectable<ActiveTransactionsResult> transactions({
    String? id,
    String? walletId,
    String? from,
    String? to,
    int? limit,
  }) => db.activeTransactions(
    spaceId,
    userId,
    id,
    walletId,
    from,
    to,
    limit ?? -1,
  );

  Future<int> insertWallet(WalletsCompanion row) =>
      into(db.wallets).insert(row);
  Future<int> insertCategory(CategoriesCompanion row) =>
      into(db.categories).insert(row);
  Future<int> insertTransaction(TransactionsCompanion row) =>
      into(db.transactions).insert(row);

  Future<int> changeWallet(String id, WalletsCompanion changes) =>
      (update(db.wallets)..where(
            (w) =>
                w.id.equals(id) &
                w.spaceId.equals(spaceId) &
                w.deletedAt.isNull(),
          ))
          .write(changes);

  Future<int> changeCategory(String id, CategoriesCompanion changes) =>
      (update(db.categories)..where(
            (c) =>
                c.id.equals(id) &
                c.spaceId.equals(spaceId) &
                c.deletedAt.isNull(),
          ))
          .write(changes);

  Future<int> changeTransaction(String id, TransactionsCompanion changes) =>
      (update(db.transactions)..where(
            (t) =>
                t.id.equals(id) &
                t.spaceId.equals(spaceId) &
                t.deletedAt.isNull(),
          ))
          .write(changes);

  // Undo is limited to the member who performed the deletion. The repository
  // checks the visible wallet and current role before restoring this row.
  Future<Transaction?> deletedByMe(String id) =>
      (select(db.transactions)..where(
            (t) =>
                t.id.equals(id) &
                t.spaceId.equals(spaceId) &
                t.deletedAt.isNotNull() &
                t.updatedBy.equals(userId) &
                (t.visibilityOverride.isNull() | t.createdBy.equals(userId)),
          ))
          .getSingleOrNull();

  Future<int> restoreTransaction(String id, DateTime now) =>
      (update(db.transactions)..where(
            (t) =>
                t.id.equals(id) &
                t.spaceId.equals(spaceId) &
                t.deletedAt.isNotNull() &
                t.updatedBy.equals(userId),
          ))
          .write(
            TransactionsCompanion(
              deletedAt: const Value(null),
              updatedAt: Value(now),
              updatedBy: Value(userId),
            ),
          );

  // Include private rows and tombstones in this guard. Do not return a count.
  Future<void> discardUnusedWallet(String id, DateTime now) async {
    final t = db.transactions;
    final history = selectOnly(t)
      ..addColumns([const Constant(1)])
      ..where(t.walletId.equals(id));
    await (update(db.wallets)..where(
          (w) =>
              w.id.equals(id) &
              w.spaceId.equals(spaceId) &
              w.deletedAt.isNull() &
              notExistsQuery(history),
        ))
        .write(
          WalletsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            updatedBy: Value(userId),
          ),
        );
  }
}
