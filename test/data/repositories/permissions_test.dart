import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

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

  final denied = throwsA(isA<PermissionDeniedFailure>());
  final hidden = throwsA(isA<NotFoundFailure>());

  test('undo restores the same shared row only for its deleter with current permissions', () async {
    final editor = await f.addUser(SpaceRole.editor);
    final item = await editor.transactions.create(f.draft());
    await editor.transactions.delete(item.id);
    expect(await owner.balance(f.shared.id), Money.zero);
    await expectLater(owner.transactions.restore(item.id), hidden);
    await f.changeMembership(editor, role: SpaceRole.viewer);
    await expectLater(editor.transactions.restore(item.id), denied);
    await f.changeMembership(editor);
    await editor.transactions.restore(item.id);
    expect((await owner.transactions.getById(item.id)).createdBy, editor.id);
    expect(await owner.balance(f.shared.id), Money.parse('-1'));
    await expectLater(editor.transactions.restore(item.id), hidden);
    await owner.transactions.delete(item.id);
    await owner.transactions.restore(item.id);
    await editor.transactions.delete(item.id);
    await f.changeMembership(editor, revoke: true);
    await expectLater(editor.transactions.restore(item.id), denied);
  });

  test(
    'viewer can undo private deletion without exposing it to the owner',
    () async {
      final viewer = await f.addUser(SpaceRole.viewer);
      final item = await viewer.transactions.create(
        f.draft(visibility: Visibility.private),
      );
      await viewer.transactions.delete(item.id);
      await expectLater(owner.transactions.restore(item.id), hidden);
      await viewer.transactions.restore(item.id);
      expect(await viewer.balance(f.shared.id), Money.parse('-1'));
      expect(await owner.balance(f.shared.id), Money.zero);
    },
  );

  for (final role in SpaceRole.values) {
    test(
      '$role may manage own private records but cannot access another creator’s',
      () async {
        final actor = await f.addUser(role);
        final wallet = await actor.createWallet(private: true, opening: 500);
        await actor.wallets.update(
          wallet.id,
          name: 'Mine',
          kind: null,
          openingBalance: Money.parse('5'),
        );
        final item = await actor.transactions.create(
          f.draft(walletId: wallet.id),
        );
        expect(item.effectiveVisibility, Visibility.private);
        await actor.transactions.update(
          item.id,
          f.draft(walletId: wallet.id, cents: 150),
        );
        await actor.wallets.archive(wallet.id);
        await actor.wallets.restore(wallet.id);
        expect(await actor.balance(wallet.id), Money.parse('3.50'));
        await expectLater(owner.wallets.getById(wallet.id), hidden);
        await expectLater(owner.wallets.archive(wallet.id), hidden);
        await expectLater(owner.wallets.discardUnused(wallet.id), hidden);
        await expectLater(
          owner.transactions.create(f.draft(walletId: wallet.id)),
          hidden,
        );
        expect(await owner.wallets.watchWallet(wallet.id).first, isNull);
        expect(await owner.wallets.watchWallets().first, hasLength(1));
        expect(
          await owner.transactions.watchTransactions(walletId: wallet.id).first,
          isEmpty,
        );
        await expectLater(owner.transactions.getById(item.id), hidden);
        await expectLater(owner.transactions.delete(item.id), hidden);
        await actor.transactions.delete(item.id);
        await actor.wallets.discardUnused(wallet.id);
        expect(await actor.balance(wallet.id), Money.parse('5'));

        final secret = await owner.createWallet(private: true);
        await expectLater(actor.wallets.getById(secret.id), hidden);
        await expectLater(
          actor.transactions.create(f.draft(walletId: secret.id)),
          hidden,
        );
      },
    );

    test(
      '$role sees shared entries plus only their own private overrides and balance',
      () async {
        final actor = await f.addUser(role);
        final shared = await owner.transactions.create(
          f.draft(type: TransactionType.income, cents: 500),
        );
        final mine = await actor.transactions.create(
          f.draft(visibility: Visibility.private, cents: 140, paidBy: owner.id),
        );
        final theirs = await owner.transactions.create(
          f.draft(visibility: Visibility.private, cents: 300, paidBy: actor.id),
        );
        expect(await owner.balance(f.shared.id), Money.parse('2'));
        expect(await actor.balance(f.shared.id), Money.parse('3.60'));
        expect(
          (await actor.wallets.watchWallets().first).single.balance,
          Money.parse('3.60'),
        );
        expect(
          (await actor.transactions.watchTransactions().first).map((t) => t.id),
          unorderedEquals([shared.id, mine.id]),
        );
        expect(
          await actor.transactions.watchTransaction(theirs.id).first,
          isNull,
        );
        await expectLater(actor.transactions.getById(theirs.id), hidden);
        await expectLater(
          actor.transactions.update(theirs.id, f.draft()),
          hidden,
        );
        await expectLater(actor.transactions.delete(theirs.id), hidden);
        await expectLater(owner.transactions.getById(mine.id), hidden);
        await actor.transactions.update(
          mine.id,
          f.draft(visibility: Visibility.private, cents: 111),
        );
        await actor.transactions.delete(mine.id);
        expect(await actor.balance(f.shared.id), Money.parse('5'));
        expect(await owner.balance(f.shared.id), Money.parse('2'));
      },
    );
  }

  test('viewer cannot mutate shared records or switch visibility to bypass permissions', () async {
    final viewer = await f.addUser(SpaceRole.viewer);
    final shared = await owner.transactions.create(f.draft());
    final private = await viewer.transactions.create(
      f.draft(visibility: Visibility.private),
    );
    await expectLater(viewer.createWallet(), denied);
    await expectLater(
      viewer.wallets.update(
        f.shared.id,
        name: 'No',
        kind: null,
        openingBalance: Money.zero,
      ),
      denied,
    );
    await expectLater(viewer.wallets.archive(f.shared.id), denied);
    await expectLater(viewer.wallets.restore(f.shared.id), denied);
    await expectLater(viewer.wallets.discardUnused(f.shared.id), denied);
    await expectLater(viewer.createCategory(), denied);
    await expectLater(
      viewer.categories.update(f.expense.id, name: 'No'),
      denied,
    );
    await expectLater(viewer.categories.delete(f.expense.id), denied);
    await expectLater(viewer.transactions.create(f.draft()), denied);
    await expectLater(
      viewer.transactions.update(
        shared.id,
        f.draft(visibility: Visibility.private),
      ),
      denied,
    );
    await expectLater(
      viewer.transactions.update(private.id, f.draft()),
      denied,
    );
    await expectLater(viewer.transactions.delete(shared.id), denied);
    expect(
      (await viewer.transactions.getById(private.id)).effectiveVisibility,
      Visibility.private,
    );
    expect(await owner.transactions.watchTransactions().first, hasLength(1));
  });

  test('editor can edit shared data and delete own rows, owner can delete any shared row', () async {
    final editor = await f.addUser(SpaceRole.editor);
    final item = await owner.transactions.create(f.draft());
    await editor.transactions.update(item.id, f.draft(cents: 22));
    await expectLater(
      editor.transactions.update(
        item.id,
        f.draft(visibility: Visibility.private),
      ),
      denied,
    );
    await editor.wallets.archive(f.shared.id);
    await editor.wallets.restore(f.shared.id);
    await editor.categories.update(f.expense.id, name: 'Food and drinks');
    await expectLater(editor.transactions.delete(item.id), denied);
    await expectLater(editor.wallets.discardUnused(f.shared.id), denied);
    await expectLater(editor.categories.delete(f.expense.id), denied);
    for (final actor in [editor, owner]) {
      final wallet = await editor.createWallet();
      final category = await editor.createCategory();
      final tx = await editor.transactions.create(
        f.draft(walletId: wallet.id, categoryId: category.id),
      );
      await actor.transactions.delete(tx.id);
      await actor.wallets.discardUnused(wallet.id);
      expect((await actor.wallets.getById(wallet.id)).id, wallet.id);
      final unused = await editor.createWallet();
      await actor.wallets.discardUnused(unused.id);
      await expectLater(actor.wallets.getById(unused.id), hidden);
      await actor.categories.delete(category.id);
    }
  });

  test(
    'owner sees identical removal outcomes with or without private activity',
    () async {
      final actor = await f.addUser(SpaceRole.viewer);
      final empty = await owner.createWallet();
      final unused = await owner.createCategory();
      final secret = await actor.transactions.create(
        f.draft(visibility: Visibility.private),
      );
      for (final wallet in [empty, f.shared]) {
        await owner.wallets.archive(wallet.id);
        expect((await owner.wallets.getById(wallet.id)).isArchived, isTrue);
        expect(await owner.balance(wallet.id), Money.zero);
        expect(
          await owner.transactions.watchTransactions(walletId: wallet.id).first,
          isEmpty,
        );
      }
      expect(await owner.wallets.watchWallets().first, isEmpty);
      for (final category in [unused, f.expense]) {
        await owner.categories.delete(category.id);
        await expectLater(owner.categories.getById(category.id), hidden);
      }
      await expectLater(owner.transactions.getById(secret.id), hidden);
      expect(await owner.balance(f.shared.id), Money.zero);
      expect(await actor.balance(f.shared.id), Money.parse('-1'));
      expect(
        (await actor.transactions.getById(secret.id)).categoryName,
        f.expense.name,
      );

      // Internal cleanup returns no usage details, even for private tombstones.
      await owner.wallets.discardUnused(f.shared.id);
      expect(await actor.balance(f.shared.id), Money.parse('-1'));
      await actor.transactions.delete(secret.id);
      await owner.wallets.discardUnused(f.shared.id);
      expect((await actor.wallets.getById(f.shared.id)).isArchived, isTrue);
    },
  );

  test(
    'non-members see no rows and cannot write even with a claimed owner role',
    () async {
      final outsider = await f.addUser(SpaceRole.owner, member: false);
      final item = await owner.transactions.create(f.draft());
      expect(await outsider.wallets.watchWallets().first, isEmpty);
      expect(await outsider.categories.watchCategories().first, isEmpty);
      expect(await outsider.transactions.watchTransactions().first, isEmpty);
      await expectLater(outsider.transactions.getById(item.id), hidden);
      await expectLater(outsider.createWallet(private: true), denied);
      await expectLater(outsider.createCategory(), denied);
      await expectLater(
        outsider.transactions.create(f.draft(visibility: Visibility.private)),
        denied,
      );
      await expectLater(
        outsider.transactions.update(item.id, f.draft()),
        denied,
      );
      await expectLater(outsider.transactions.delete(item.id), denied);
    },
  );

  test('existing repositories honor role changes and live streams lose revoked access', () async {
    final actor = await f.addUser(SpaceRole.editor);
    final item = await actor.transactions.create(f.draft());
    await f.changeMembership(actor, role: SpaceRole.viewer);
    await expectLater(actor.transactions.delete(item.id), denied);
    await expectLater(actor.createWallet(), denied);
    final rows = StreamIterator(actor.transactions.watchTransaction(item.id));
    addTearDown(rows.cancel);
    expect(await rows.moveNext(), isTrue);
    expect(rows.current?.id, item.id);
    await f.changeMembership(actor, revoke: true);
    expect(await rows.moveNext(), isTrue);
    expect(rows.current, isNull);
    await expectLater(actor.transactions.getById(item.id), hidden);
    await expectLater(actor.createWallet(private: true), denied);
    expect(await actor.wallets.watchWallets().first, isEmpty);
    expect(await actor.categories.watchCategories().first, isEmpty);
  });
}
