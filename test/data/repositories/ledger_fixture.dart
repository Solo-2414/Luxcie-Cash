import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/data/local/app_database.dart' as db;
import 'package:luxcie/data/repositories/category_repository.dart';
import 'package:luxcie/data/repositories/local_context_repository.dart';
import 'package:luxcie/data/repositories/transaction_repository.dart';
import 'package:luxcie/data/repositories/wallet_repository.dart';
import 'package:luxcie/features/categories/domain/category.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:uuid/uuid.dart';

final class LedgerFixture {
  final database = db.AppDatabase(NativeDatabase.memory());
  DateTime now = DateTime.utc(2026, 12, 1);
  DateTime clock() => now;
  late final Actor owner;
  late final Category expense;
  late final Category income;
  late final Wallet shared;
  static const uuid = Uuid();

  Future<void> initialize() async {
    final context = await DriftLocalContextRepository(database)
        .watchContext()
        .first;
    owner = Actor(this, context);
    expense =
        (await owner.categories
                .watchCategories(type: TransactionType.expense)
                .first)
            .first;
    income =
        (await owner.categories
                .watchCategories(type: TransactionType.income)
                .first)
            .first;
    shared = await owner.createWallet();
  }

  Future<void> _join(LocalUser user, Space space, SpaceRole role) async {
    await database
        .into(database.spaceMembers)
        .insert(
          db.SpaceMembersCompanion.insert(
            id: uuid.v4(),
            spaceId: space.id,
            userId: user.id,
            role: role.name,
            createdBy: owner.id,
            updatedBy: owner.id,
          ),
        );
  }

  Future<Actor> addUser(SpaceRole role, {bool member = true}) async {
    final user = LocalUser(id: uuid.v4(), displayName: role.name);
    await database
        .into(database.users)
        .insert(
          db.UsersCompanion.insert(
            id: user.id,
            displayName: user.displayName,
            createdBy: user.id,
            updatedBy: user.id,
          ),
        );
    if (member) await _join(user, owner.context.space, role);
    return Actor(
      this,
      LocalContext(user: user, space: owner.context.space, role: role),
    );
  }

  Future<Actor> otherSpace() async {
    final space = Space(id: uuid.v4(), name: 'Other Space', currency: 'PHP');
    await database
        .into(database.spaces)
        .insert(
          db.SpacesCompanion.insert(
            id: space.id,
            name: space.name,
            createdBy: owner.id,
            updatedBy: owner.id,
          ),
        );
    await _join(owner.context.user, space, SpaceRole.owner);
    return Actor(
      this,
      LocalContext(
        user: owner.context.user,
        space: space,
        role: SpaceRole.owner,
      ),
    );
  }

  Future<void> changeMembership(
    Actor actor, {
    SpaceRole? role,
    bool revoke = false,
  }) async {
    await (database.update(database.spaceMembers)..where(
          (m) =>
              m.userId.equals(actor.id) &
              m.spaceId.equals(actor.context.space.id),
        ))
        .write(
          db.SpaceMembersCompanion(
            role: Value(role?.name ?? actor.context.role.name),
            deletedAt: Value(revoke ? now : null),
            updatedBy: Value(owner.id),
            updatedAt: Value(now),
          ),
        );
  }

  TransactionDraft draft({
    String? walletId,
    String? categoryId,
    int cents = 100,
    TransactionType type = TransactionType.expense,
    String date = '2026-12-01',
    Visibility? visibility,
    String? paidBy,
    String? note,
  }) => TransactionDraft(
    walletId: walletId ?? shared.id,
    categoryId:
        categoryId ?? (type == TransactionType.income ? income.id : expense.id),
    amount: Money.fromCentavos(cents),
    type: type,
    date: date,
    visibilityOverride: visibility,
    paidBy: paidBy,
    note: note,
  );
}

final class Actor {
  Actor(LedgerFixture fixture, this.context)
    : wallets = DriftWalletRepository(fixture.database, context, fixture.clock),
      categories = DriftCategoryRepository(
        fixture.database,
        context,
        fixture.clock,
      ),
      transactions = DriftTransactionRepository(
        fixture.database,
        context,
        fixture.clock,
      );

  final LocalContext context;
  final DriftWalletRepository wallets;
  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  String get id => context.user.id;

  Future<Wallet> createWallet({bool private = false, int opening = 0}) =>
      wallets.create(
        name: 'Cash',
        visibility: private ? Visibility.private : Visibility.shared,
        openingBalance: Money.fromCentavos(opening),
      );

  Future<Category> createCategory() =>
      categories.create(name: 'Fruit', type: TransactionType.expense);

  Future<Money> balance(String id) async =>
      (await wallets.watchWallet(id).first)!.balance;
}
