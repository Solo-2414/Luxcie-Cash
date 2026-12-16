import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/data/local/app_database.dart';
import 'package:uuid/uuid.dart';

import 'schema/schema.dart';

class _InterruptedDatabase extends AppDatabase {
  _InterruptedDatabase(super.executor);

  @override
  Future<void> batch(FutureOr<void> Function(Batch) runInBatch) async {
    await super.batch(runInBatch);
    throw StateError('Interrupted seed');
  }
}

void main() {
  test('fresh databases match the exported v1 schema', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await SchemaVerifier(GeneratedHelper()).migrateAndValidate(db, 1);
    expect(db.schemaVersion, 1);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      1,
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('creates one local owner and exactly the default categories', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initialize();
    final user = await db.select(db.users).getSingle();
    final space = await db.select(db.spaces).getSingle();
    final member = await db.select(db.spaceMembers).getSingle();
    expect(user.displayName, 'Me');
    expect(space.name, 'Personal');
    expect(space.currency, 'PHP');
    expect(space.isHidden, isTrue);
    expect(member.userId, user.id);
    expect(member.spaceId, space.id);
    expect(member.role, 'owner');
    expect(await db.select(db.wallets).get(), isEmpty);
    expect(await db.select(db.transactions).get(), isEmpty);

    final categories = await db.select(db.categories).get();
    expect(categories, hasLength(14));
    expect(
      categories.every((c) => c.spaceId == space.id && c.isDefault),
      isTrue,
    );
    expect(
      categories.where((c) => c.type == 'income').map((c) => c.name),
      unorderedEquals([
        'Salary',
        'Business',
        'Allowance',
        'Gifts',
        'Other Income',
      ]),
    );
    expect(
      categories.where((c) => c.type == 'expense').map((c) => c.name),
      unorderedEquals([
        'Food',
        'Groceries',
        'Transportation',
        'Bills',
        'Shopping',
        'Health',
        'Entertainment',
        'Education',
        'Other Expense',
      ]),
    );

    final ids = <String>{};
    for (final table in db.allTables) {
      final rows = await db
          .customSelect('SELECT * FROM ${table.actualTableName}')
          .get();
      for (final row in rows) {
        final id = row.read<String>('id');
        expect(
          id,
          matches(
            RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
            ),
          ),
        );
        expect(ids.add(id), isTrue);
        expect(row.read<String>('created_by'), user.id);
        expect(row.read<String>('updated_by'), user.id);
        expect(row.read<int>('created_at'), isPositive);
        expect(
          row.read<int>('updated_at'),
          greaterThanOrEqualTo(row.read<int>('created_at')),
        );
        expect(row.data['deleted_at'], isNull);
      }
    }
  });

  group('wallet and transaction constraints', () {
    const uuid = Uuid();
    late AppDatabase db;
    late String userId;
    late String spaceId;
    late String walletId;
    late String categoryId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      userId = (await db.select(db.users).getSingle()).id;
      spaceId = (await db.select(db.spaces).getSingle()).id;
      categoryId = (await db.select(db.categories).get())
          .firstWhere((c) => c.type == 'expense')
          .id;
      walletId = uuid.v4();
      await db
          .into(db.wallets)
          .insert(
            WalletsCompanion.insert(
              id: walletId,
              spaceId: spaceId,
              ownerId: userId,
              name: 'Cash',
              visibility: 'shared',
              createdBy: userId,
              updatedBy: userId,
            ),
          );
    });

    Future<int> insertTransaction({String? visibilityOverride}) {
      return db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: uuid.v4(),
              spaceId: spaceId,
              walletId: walletId,
              categoryId: categoryId,
              amountCentavos: 1,
              type: 'expense',
              transactionDate: '2024-02-29',
              paidBy: userId,
              visibilityOverride: Value(visibilityOverride),
              createdBy: userId,
              updatedBy: userId,
            ),
          );
    }

    test(
      'wallet defaults and transaction dates survive a round trip',
      () async {
        final wallet = await db.select(db.wallets).getSingle();
        expect(wallet.openingBalanceCentavos, 0);
        expect(wallet.kind, isNull);
        expect(wallet.archivedAt, isNull);
        await insertTransaction();
        final item = await db.select(db.transactions).getSingle();
        expect(item.amountCentavos, 1);
        expect(item.transactionDate, '2024-02-29');
        expect(item.visibilityOverride, isNull);
        expect(item.note, isNull);
      },
    );

    test(
      'visibility is inherited at query time and may only become private',
      () async {
        await insertTransaction();
        await insertTransaction(visibilityOverride: 'private');
        final active = db.activeTransactions(
          spaceId,
          userId,
          null,
          null,
          null,
          null,
          -1,
        );
        expect(
          await db
              .activeTransactions(uuid.v4(), userId, null, null, null, null, -1)
              .get(),
          isEmpty,
        );
        final entries = await active.get();
        expect(
          entries
              .singleWhere((e) => e.visibilityOverride == null)
              .effectiveVisibility,
          'shared',
        );
        expect(
          entries
              .singleWhere((e) => e.visibilityOverride != null)
              .effectiveVisibility,
          'private',
        );
        await db
            .update(db.wallets)
            .write(
              WalletsCompanion(
                visibility: const Value('private'),
                updatedAt: Value(DateTime.now().toUtc()),
                updatedBy: Value(userId),
              ),
            );
        expect((await active.get()).map((e) => e.effectiveVisibility), [
          'private',
          'private',
        ]);
        await expectLater(
          insertTransaction(visibilityOverride: 'shared'),
          throwsA(isA<SqliteException>()),
        );

        final now = DateTime.now().toUtc();
        await (db.update(
          db.transactions,
        )..where((t) => t.id.equals(entries.first.id))).write(
          TransactionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            updatedBy: Value(userId),
          ),
        );
        expect(await active.get(), hasLength(1));
        expect(await db.select(db.transactions).get(), hasLength(2));
      },
    );

    test(
      'SQLite rejects invalid money, dates, identifiers and text values',
      () async {
        await insertTransaction();
        for (final update in [
          "users SET id = 'invalid'",
          "space_members SET role = 'guest'",
          "wallets SET visibility = 'public'",
          "wallets SET kind = 'other'",
          'wallets SET opening_balance_centavos = 1.5',
          "categories SET type = 'other'",
          "transactions SET type = 'transfer'",
          "transactions SET visibility_override = 'public'",
          'transactions SET amount_centavos = 0',
          'transactions SET amount_centavos = -1',
          'transactions SET amount_centavos = 1.5',
          "transactions SET transaction_date = '2025-02-29'",
          "transactions SET transaction_date = '2024-2-29'",
          "transactions SET transaction_date = '2024-02-29T12:00:00Z'",
        ]) {
          await expectLater(
            db.customStatement('UPDATE $update'),
            throwsA(
              isA<SqliteException>().having(
                (e) => e.extendedResultCode,
                'SQLITE_CONSTRAINT_CHECK',
                275,
              ),
            ),
            reason: update,
          );
        }
      },
    );

    test(
      'foreign keys tie wallet, category type and payer to the same Space',
      () async {
        await insertTransaction();
        final otherSpace = uuid.v4();
        await db
            .into(db.spaces)
            .insert(
              SpacesCompanion.insert(
                id: otherSpace,
                name: 'Other',
                createdBy: userId,
                updatedBy: userId,
              ),
            );
        final wrongCategory = uuid.v4();
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: wrongCategory,
                name: 'Other',
                type: 'expense',
                spaceId: otherSpace,
                createdBy: userId,
                updatedBy: userId,
              ),
            );
        final foreignKeyFailure = throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'SQLITE_CONSTRAINT_FOREIGNKEY',
            787,
          ),
        );
        for (final change in [
          TransactionsCompanion(spaceId: Value(otherSpace)),
          TransactionsCompanion(categoryId: Value(wrongCategory)),
          const TransactionsCompanion(type: Value('income')),
          TransactionsCompanion(paidBy: Value(uuid.v4())),
          TransactionsCompanion(walletId: Value(uuid.v4())),
        ]) {
          await expectLater(
            db.update(db.transactions).write(change),
            foreignKeyFailure,
          );
        }
      },
    );
  });

  group('persistent launch', () {
    late Directory directory;
    late File file;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('luxcie_test_');
      file = File('${directory.path}/luxcie.sqlite');
    });
    tearDown(() async {
      await directory.delete(recursive: true);
    });

    test(
      'reopening keeps identifiers and never restores deleted categories',
      () async {
        final db = AppDatabase(NativeDatabase(file));
        await db.initialize();
        final user = await db.select(db.users).getSingle();
        final space = await db.select(db.spaces).getSingle();
        final categories = await db.select(db.categories).get();
        final deleted = categories.first;
        final now = DateTime.now().toUtc();
        await (db.update(
          db.categories,
        )..where((c) => c.id.equals(deleted.id))).write(
          CategoriesCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            updatedBy: Value(user.id),
          ),
        );
        await db.close();

        final reopened = AppDatabase(NativeDatabase(file));
        addTearDown(reopened.close);
        await reopened.initialize();
        expect(await reopened.select(reopened.users).getSingle(), user);
        expect(await reopened.select(reopened.spaces).getSingle(), space);
        expect(
          (await reopened.select(reopened.spaceMembers).getSingle()).userId,
          user.id,
        );
        final saved = await reopened.select(reopened.categories).get();
        expect(
          saved.map((c) => c.id),
          unorderedEquals(categories.map((c) => c.id)),
        );
        expect(
          saved.singleWhere((c) => c.id == deleted.id).deletedAt,
          isNotNull,
        );
        expect(
          (await reopened.customSelect('PRAGMA foreign_keys').getSingle())
              .read<int>('foreign_keys'),
          1,
        );
      },
    );

    test(
      'interruption during seeding rolls back creation and allows a retry',
      () async {
        final db = _InterruptedDatabase(NativeDatabase(file));
        try {
          await expectLater(
            db.initialize(),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                'Interrupted seed',
              ),
            ),
          );
        } finally {
          await db.close();
        }

        final retry = AppDatabase(NativeDatabase(file));
        addTearDown(retry.close);
        await retry.initialize();
        expect((await retry.select(retry.users).getSingle()).displayName, 'Me');
        expect(await retry.select(retry.categories).get(), hasLength(14));
      },
    );
  });
}
