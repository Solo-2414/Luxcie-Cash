import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/features/categories/application/category_repository_provider.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/application/transaction_repository_provider.dart';
import 'package:luxcie/features/wallets/application/wallet_repository_provider.dart';
import 'package:luxcie/features/wallets/application/wallet_providers.dart';

import 'ledger_fixture.dart';

void main() {
  late LedgerFixture f;
  setUp(() async {
    f = LedgerFixture();
    addTearDown(f.database.close);
    await f.initialize();
  });

  test('local providers resolve the seeded user and hidden Space', () async {
    final container = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(f.database)],
    );
    final subscription = container.listen(
      localContextProvider.future,
      (_, _) {},
    );
    final context = await subscription.read();
    expect(context.user.displayName, 'Me');
    expect(context.space.name, 'Personal');
    expect(context.space.isHidden, isTrue);
    expect(context.space.currency, 'PHP');
    expect(context.role, SpaceRole.owner);
    expect(container.read(currentUserProvider).requireValue.id, f.owner.id);
    expect(
      container.read(activeSpaceProvider).requireValue.id,
      f.shared.spaceId,
    );
  });

  test('repositories follow user and Space changes without recreating the container', () async {
    final viewer = await f.addUser(SpaceRole.viewer);
    final other = await f.otherSpace();
    final private = await f.owner.createWallet(private: true);
    await f.owner.transactions.create(f.draft(visibility: Visibility.private));
    final contexts = StreamController<LocalContext>();
    addTearDown(contexts.close);
    final container = ProviderContainer.test(
      overrides: [
        databaseProvider.overrideWithValue(f.database),
        clockProvider.overrideWithValue(f.clock),
        localContextProvider.overrideWith((ref) => contexts.stream),
      ],
    );

    final list = container.listen(walletsProvider.future, (_, _) {});
    final details = container.listen(
      walletProvider(private.id).future,
      (_, _) {},
    );
    final walletRepo = container.listen(
      walletRepositoryProvider.future,
      (_, _) {},
    );
    final categoryRepo = container.listen(
      categoryRepositoryProvider.future,
      (_, _) {},
    );
    final transactionRepo = container.listen(
      transactionRepositoryProvider.future,
      (_, _) {},
    );
    Future<void> verify(
      Actor actor,
      int wallets,
      int categories,
      int transactions,
    ) async {
      contexts.add(actor.context);
      await container.pump();
      final w = await walletRepo.read();
      final c = await categoryRepo.read();
      final t = await transactionRepo.read();
      expect(await w.watchWallets().first, hasLength(wallets));
      expect(await list.read(), hasLength(wallets));
      expect(
        (await details.read())?.wallet.id,
        actor == f.owner ? private.id : null,
      );
      expect(await c.watchCategories().first, hasLength(categories));
      expect(await t.watchTransactions().first, hasLength(transactions));
      expect(container.read(currentUserProvider).requireValue.id, actor.id);
      expect(
        container.read(activeSpaceProvider).requireValue.id,
        actor.context.space.id,
      );
    }

    await verify(f.owner, 2, 14, 1);
    await verify(viewer, 1, 14, 0);
    await verify(f.owner, 2, 14, 1);
    await verify(other, 0, 0, 0);
  });
}
