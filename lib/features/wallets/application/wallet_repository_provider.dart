import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/data/repositories/wallet_repository.dart';
import 'package:luxcie/features/wallets/domain/wallet_repository.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';

final walletRepositoryProvider = FutureProvider<WalletRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final clock = ref.watch(clockProvider);
  return ref
      .watch(localContextProvider.future)
      .then((context) => DriftWalletRepository(db, context, clock));
});
