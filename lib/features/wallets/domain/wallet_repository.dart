import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';

abstract interface class WalletRepository {
  Stream<List<WalletWithBalance>> watchWallets({bool includeArchived = false});
  Stream<WalletWithBalance?> watchWallet(String id);
  Future<Wallet> getById(String id);
  Future<Wallet> create({
    required String name,
    required Visibility visibility,
    Money openingBalance = Money.zero,
    WalletKind? kind,
  });
  Future<Wallet> update(
    String id, {
    required String name,
    required Money openingBalance,
    required WalletKind? kind,
  });
  Future<void> archive(String id);
  Future<void> restore(String id);
  Future<void> delete(String id);
}
