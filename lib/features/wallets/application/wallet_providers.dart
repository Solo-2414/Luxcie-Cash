import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/wallets/application/wallet_repository_provider.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:luxcie/features/wallets/domain/wallet_repository.dart';

final walletsProvider = StreamProvider.autoDispose<List<WalletWithBalance>>(
  (ref) => ref
      .watch(walletRepositoryProvider.future)
      .asStream()
      .asyncExpand((repo) => repo.watchWallets(includeArchived: true)),
);

final walletProvider = StreamProvider.autoDispose
    .family<WalletWithBalance?, String>(
      (ref, id) => ref
          .watch(walletRepositoryProvider.future)
          .asStream()
          .asyncExpand((repo) => repo.watchWallet(id)),
    );

final walletActionsProvider = Provider.autoDispose(
  (ref) => ref.watch(walletRepositoryProvider).whenData(WalletActions.new),
);

final class WalletActions {
  const WalletActions(this._repository);
  final WalletRepository _repository;

  Future<void> save({
    required Wallet? wallet,
    required String name,
    required WalletKind? kind,
    required Money openingBalance,
    required Visibility visibility,
  }) async {
    if (wallet == null) {
      await _repository.create(
        name: name,
        kind: kind,
        openingBalance: openingBalance,
        visibility: visibility,
      );
    } else {
      await _repository.update(
        wallet.id,
        name: name,
        kind: kind,
        openingBalance: openingBalance,
      );
    }
  }

  Future<void> setArchived(String id, {required bool archived}) =>
      archived ? _repository.archive(id) : _repository.restore(id);
}
