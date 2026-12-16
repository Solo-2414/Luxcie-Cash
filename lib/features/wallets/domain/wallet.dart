import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';

enum WalletKind { cash, bank, ewallet }

final class Wallet {
  const Wallet({
    required this.id,
    required this.spaceId,
    required this.ownerId,
    required this.name,
    required this.visibility,
    required this.openingBalance,
    this.kind,
    this.archivedAt,
  });
  final String id;
  final String spaceId;
  final String ownerId;
  final String name;
  final WalletKind? kind;
  final Visibility visibility;
  final Money openingBalance;
  final DateTime? archivedAt;
  bool get isArchived => archivedAt != null;
}

final class WalletWithBalance {
  const WalletWithBalance(this.wallet, this.balance);
  final Wallet wallet;
  final Money balance;
}
