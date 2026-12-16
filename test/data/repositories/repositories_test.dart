import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';

import 'ledger_fixture.dart';

void main() {
  late LedgerFixture f;
  late Actor owner;
  setUp(() async {
    f = LedgerFixture();
    addTearDown(f.database.close);
    await f.initialize();
    owner = f.owner;
  });

  final missing = throwsA(isA<NotFoundFailure>());
  final invalid = throwsA(isA<ValidationFailure>());

  test(
    'CRUD preserves creation data, stamps updates and keeps tombstones',
    () async {
      final db = f.database;
      final wallet = await owner.createWallet(opening: 300);
      final category = await owner.createCategory();
      final item = await owner.transactions.create(
        f.draft(walletId: wallet.id, categoryId: category.id),
      );
      expect(item.paidBy, owner.id);
      expect(category.isDefault, isFalse);
      expect(f.expense.isDefault, isTrue);
      final created = f.now;
      f.now = f.now.add(const Duration(days: 1));
      final editor = await f.addUser(SpaceRole.editor);
      final updated = await editor.wallets.update(
        wallet.id,
        name: ' Bank ',
        openingBalance: Money.parse('5'),
        kind: WalletKind.bank,
      );
      expect(updated.name, 'Bank');
      expect(updated.kind, WalletKind.bank);
      expect(
        (await editor.categories.update(category.id, name: ' Apples ')).name,
        'Apples',
      );
      final edited = await editor.transactions.update(
        item.id,
        f.draft(
          walletId: wallet.id,
          categoryId: category.id,
          note: 'A note',
          cents: 150,
        ),
      );
      expect(edited.id, item.id);
      expect(edited.paidBy, owner.id);
      expect(edited.note, 'A note');
      expect(await owner.balance(wallet.id), Money.parse('3.50'));
      await owner.wallets.discardUnused(wallet.id);
      expect((await owner.wallets.getById(wallet.id)).id, wallet.id);

      final records = {
        'wallets': wallet.id,
        'categories': category.id,
        'transactions': item.id,
      };
      for (final record in records.entries) {
        final row = await db
            .customSelect(
              'SELECT * FROM ${record.key} WHERE id = ?',
              variables: [Variable(record.value)],
            )
            .getSingle();
        expect(row.read<String>('created_by'), owner.id);
        expect(row.read<String>('updated_by'), editor.id);
        expect(row.read<DateTime>('created_at').toUtc(), created);
        expect(row.read<DateTime>('updated_at').toUtc(), f.now);
        expect(row.data['deleted_at'], isNull);
      }
      f.now = f.now.add(const Duration(days: 1));
      await owner.transactions.delete(item.id);
      expect(await owner.balance(wallet.id), Money.parse('5'));
      await owner.wallets.discardUnused(wallet.id);
      await owner.categories.delete(category.id);
      await expectLater(owner.transactions.getById(item.id), missing);
      await expectLater(owner.categories.getById(category.id), missing);
      expect(await owner.transactions.watchTransaction(item.id).first, isNull);
      expect(await owner.balance(wallet.id), Money.parse('5'));
      expect(await owner.categories.watchCategories().first, hasLength(14));
      records.remove('wallets');
      for (final record in records.entries) {
        final row = await db
            .customSelect(
              'SELECT * FROM ${record.key} WHERE id = ?',
              variables: [Variable(record.value)],
            )
            .getSingle();
        expect(row.read<DateTime>('deleted_at').toUtc(), f.now);
        expect(row.read<DateTime>('updated_at').toUtc(), f.now);
        expect(row.read<String>('updated_by'), owner.id);
      }
    },
  );

  test(
    'internal cleanup soft-deletes an unused wallet with audit fields',
    () async {
      final wallet = await owner.createWallet();
      f.now = f.now.add(const Duration(days: 1));
      await owner.wallets.discardUnused(wallet.id);
      await expectLater(owner.wallets.getById(wallet.id), missing);
      expect(await owner.wallets.watchWallet(wallet.id).first, isNull);
      final db = f.database;
      final row = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals(wallet.id))).getSingle();
      expect(row.deletedAt?.toUtc(), f.now);
      expect(row.updatedAt.toUtc(), f.now);
      expect(row.updatedBy, owner.id);
    },
  );

  test('deleted categories resolve only on existing transactions and preserve balances', () async {
    final category = await owner.createCategory();
    final draft = f.draft(categoryId: category.id);
    final item = await owner.transactions.create(draft);
    final other = await owner.transactions.create(f.draft());
    await owner.categories.delete(category.id);
    await expectLater(owner.categories.getById(category.id), missing);
    expect(
      (await owner.categories.watchCategories().first).map((c) => c.id),
      isNot(contains(category.id)),
    );
    final history = (await owner.transactions.watchTransactions().first)
        .singleWhere((t) => t.id == item.id);
    expect(history.categoryId, category.id);
    expect(history.categoryName, category.name);
    expect(await owner.balance(f.shared.id), Money.parse('-2'));
    await expectLater(owner.transactions.create(draft), missing);
    await expectLater(owner.transactions.update(other.id, draft), missing);
    await expectLater(
      owner.transactions.update(
        item.id,
        f.draft(categoryId: category.id, type: TransactionType.income),
      ),
      invalid,
    );
    final edited = await owner.transactions.update(
      item.id,
      f.draft(categoryId: category.id, note: 'Revised'),
    );
    expect(edited.categoryName, category.name);
    expect(edited.note, 'Revised');
  });

  test(
    'archived wallets retain history and reject new entries and incoming moves',
    () async {
      final history = await owner.transactions.create(f.draft());
      final other = await owner.createWallet();
      final outside = await owner.transactions.create(
        f.draft(walletId: other.id),
      );
      await owner.wallets.archive(f.shared.id);
      expect((await owner.wallets.getById(f.shared.id)).archivedAt, f.now);
      expect(await owner.wallets.watchWallets().first, hasLength(1));
      expect(
        await owner.wallets.watchWallets(includeArchived: true).first,
        hasLength(2),
      );
      expect(
        (await owner.transactions.getById(history.id)).walletId,
        f.shared.id,
      );
      final archived = throwsA(isA<ArchivedWalletFailure>());
      await expectLater(owner.transactions.create(f.draft()), archived);
      await expectLater(
        owner.transactions.update(outside.id, f.draft()),
        archived,
      );
      expect((await owner.transactions.getById(outside.id)).walletId, other.id);
      await owner.transactions.update(history.id, f.draft(cents: 33));
      expect(await owner.balance(f.shared.id), Money.parse('-.33'));
      await owner.wallets.restore(f.shared.id);
      await owner.transactions.create(f.draft());
      expect(await owner.wallets.watchWallets().first, hasLength(2));
    },
  );

  test('validates inputs before writing and isolates Spaces', () async {
    await expectLater(
      owner.wallets.create(name: ' ', visibility: Visibility.shared),
      invalid,
    );
    await expectLater(owner.categories.update(f.expense.id, name: ''), invalid);
    for (final draft in [
      f.draft(cents: 0),
      f.draft(cents: -1),
      f.draft(categoryId: f.income.id),
      f.draft(visibility: Visibility.shared),
      f.draft(paidBy: 'unknown'),
      f.draft(date: '2026-02-29'),
      f.draft(date: '2026-1-01'),
      f.draft(date: '2026-12-01T00:00:00Z'),
    ]) {
      await expectLater(owner.transactions.create(draft), invalid);
    }
    final other = await f.otherSpace();
    final wallet = await other.createWallet();
    final category = await other.createCategory();
    await expectLater(
      owner.transactions.create(f.draft(walletId: wallet.id)),
      missing,
    );
    await expectLater(
      owner.transactions.create(f.draft(categoryId: category.id)),
      missing,
    );
    final item = await other.transactions.create(
      f.draft(walletId: wallet.id, categoryId: category.id),
    );
    await expectLater(owner.transactions.getById(item.id), missing);
    await expectLater(owner.wallets.getById(wallet.id), missing);
    await expectLater(owner.categories.getById(category.id), missing);
    expect(await owner.transactions.watchTransactions().first, isEmpty);
  });

  test(
    'balances stream opening, income, expense, edit and soft deletion',
    () async {
      final wallet = await owner.createWallet(opening: -100);
      final iterator = StreamIterator(owner.wallets.watchWallet(wallet.id));
      addTearDown(iterator.cancel);
      Future<void> next(int cents) async {
        expect(await iterator.moveNext(), isTrue);
        expect(iterator.current!.balance, Money.fromCentavos(cents));
      }

      await next(-100);
      await owner.transactions.create(
        f.draft(walletId: wallet.id, type: TransactionType.income, cents: 250),
      );
      await next(150);
      final expense = await owner.transactions.create(
        f.draft(walletId: wallet.id, cents: 200),
      );
      await next(-50);
      await owner.transactions.update(
        expense.id,
        f.draft(walletId: wallet.id, cents: 150),
      );
      await next(0);
      await owner.transactions.delete(expense.id);
      await next(150);
    },
  );

  test(
    'category and transaction streams reflect inserts, edits and tombstones',
    () async {
      final categories = StreamIterator(
        owner.categories.watchCategories(type: TransactionType.expense),
      );
      final transactions = StreamIterator(
        owner.transactions.watchTransactions(),
      );
      addTearDown(categories.cancel);
      addTearDown(transactions.cancel);
      expect(await categories.moveNext(), isTrue);
      final count = categories.current.length;
      final category = await owner.createCategory();
      expect(await categories.moveNext(), isTrue);
      expect(categories.current, hasLength(count + 1));
      expect(await transactions.moveNext(), isTrue);
      expect(transactions.current, isEmpty);
      final row = await owner.transactions.create(
        f.draft(categoryId: category.id),
      );
      expect(await transactions.moveNext(), isTrue);
      expect(transactions.current.single.id, row.id);
      await owner.transactions.update(
        row.id,
        f.draft(categoryId: category.id, cents: 17),
      );
      expect(await transactions.moveNext(), isTrue);
      expect(transactions.current.single.amount, Money.parse('.17'));
      await owner.transactions.delete(row.id);
      expect(await transactions.moveNext(), isTrue);
      expect(transactions.current, isEmpty);
      await owner.categories.delete(category.id);
      expect(await categories.moveNext(), isTrue);
      expect(categories.current, hasLength(count));
      await expectLater(
        owner.transactions.create(f.draft(categoryId: category.id)),
        missing,
      );
    },
  );

  test('balance overflow is typed and never rounded', () async {
    final wallet = await owner.createWallet(opening: 9223372036854775807);
    await owner.transactions.create(
      f.draft(walletId: wallet.id, type: TransactionType.income, cents: 1),
    );
    await expectLater(
      owner.balance(wallet.id),
      throwsA(isA<MoneyOverflowFailure>()),
    );
  });

  test(
    'wallet and inclusive date filters precede the limit and ties use UUID',
    () async {
      final repo = owner.transactions;
      final other = await owner.createWallet();
      await repo.create(f.draft(date: '2026-11-30'));
      final first = await repo.create(f.draft());
      final end = await repo.create(f.draft(date: '2026-12-31'));
      final tie = await repo.create(f.draft(date: '2026-12-31'));
      await repo.create(f.draft(date: '2027-01-01'));
      await repo.create(f.draft(walletId: other.id, date: '2026-12-31'));
      final ties = [end.id, tie.id]..sort((a, b) => b.compareTo(a));
      final rows = await repo
          .watchTransactions(
            walletId: f.shared.id,
            from: '2026-12-01',
            to: '2026-12-31',
          )
          .first;
      expect(rows.map((t) => t.id), [...ties, first.id]);
      final limited = await repo
          .watchTransactions(
            walletId: f.shared.id,
            from: '2026-12-31',
            to: '2026-12-31',
            limit: 1,
          )
          .first;
      expect(limited.single.id, ties.first);
      await expectLater(
        repo.watchTransactions(from: '2026-02-29').first,
        invalid,
      );
      await expectLater(
        repo.watchTransactions(from: '2026-12-01', to: '2026-11-30').first,
        invalid,
      );
      await expectLater(repo.watchTransactions(limit: 0).first, invalid);
    },
  );
}
