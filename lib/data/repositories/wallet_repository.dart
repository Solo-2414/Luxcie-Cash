import 'package:drift/drift.dart' show Value;
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/data/local/app_database.dart' as db;
import 'package:luxcie/data/repositories/scoped_repository.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:luxcie/features/wallets/domain/wallet_repository.dart';

final class DriftWalletRepository extends ScopedRepository
    implements WalletRepository {
  DriftWalletRepository(super.db, super.context, super.clock);

  Wallet _model(db.Wallet row) => Wallet(
    id: row.id,
    spaceId: row.spaceId,
    ownerId: row.ownerId,
    name: row.name,
    visibility: Visibility.values.byName(row.visibility),
    openingBalance: Money.fromCentavos(row.openingBalanceCentavos),
    kind: row.kind == null ? null : WalletKind.values.byName(row.kind!),
    archivedAt: row.archivedAt?.toUtc(),
  );

  WalletWithBalance _balance(db.WalletBalancesResult row) =>
      WalletWithBalance(_model(row.w), Money.fromCentavos(row.balance!));

  @override
  Stream<List<WalletWithBalance>> watchWallets({
    bool includeArchived = false,
  }) => watchLocal(
    dao.balances(includeArchived: includeArchived).map(_balance).watch(),
  );

  @override
  Stream<WalletWithBalance?> watchWallet(String id) => watchLocal(
    dao
        .balances(id: id, includeArchived: true)
        .map(_balance)
        .watchSingleOrNull(),
  );

  @override
  Future<Wallet> getById(String id) => readLocal(
    () async => _model(requireRow(await dao.wallet(id).getSingleOrNull())),
  );

  @override
  Future<Wallet> create({
    required String name,
    required Visibility visibility,
    Money openingBalance = Money.zero,
    WalletKind? kind,
  }) => write((role, now) async {
    authorize(role, visibility);
    final id = newId();
    await dao.insertWallet(
      db.WalletsCompanion.insert(
        id: id,
        spaceId: spaceId,
        ownerId: userId,
        name: checkedName(name),
        visibility: visibility.name,
        openingBalanceCentavos: Value(openingBalance.centavos),
        kind: Value(kind?.name),
        createdAt: Value(now),
        updatedAt: Value(now),
        createdBy: userId,
        updatedBy: userId,
      ),
    );
    return getById(id);
  });

  Future<void> _checkWritable(
    String id,
    SpaceRole role, {
    bool deleting = false,
  }) async {
    final row = requireRow(await dao.wallet(id).getSingleOrNull());
    authorize(
      role,
      Visibility.values.byName(row.visibility),
      creator: row.createdBy,
      deleting: deleting,
    );
  }

  @override
  Future<Wallet> update(
    String id, {
    required String name,
    required Money openingBalance,
    required WalletKind? kind,
  }) => write((role, now) async {
    await _checkWritable(id, role);
    await dao.changeWallet(
      id,
      db.WalletsCompanion(
        name: Value(checkedName(name)),
        openingBalanceCentavos: Value(openingBalance.centavos),
        kind: Value(kind?.name),
        updatedAt: Value(now),
        updatedBy: Value(userId),
      ),
    );
    return getById(id);
  });

  @override
  Future<void> archive(String id) => _setArchived(id, true);

  @override
  Future<void> restore(String id) => _setArchived(id, false);

  Future<void> _setArchived(String id, bool archived) =>
      write((role, now) async {
        await _checkWritable(id, role);
        await dao.changeWallet(
          id,
          db.WalletsCompanion(
            archivedAt: Value(archived ? now : null),
            updatedAt: Value(now),
            updatedBy: Value(userId),
          ),
        );
      });

  @override
  Future<void> delete(String id) => write((role, now) async {
    await _checkWritable(id, role, deleting: true);
    if (await dao.walletInUse(id)) throw const InUseFailure();
    await dao.changeWallet(
      id,
      db.WalletsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        updatedBy: Value(userId),
      ),
    );
  });
}
