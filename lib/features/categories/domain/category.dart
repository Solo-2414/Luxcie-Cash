import 'package:luxcie/features/transactions/domain/transaction_type.dart';

final class Category {
  const Category({
    required this.id,
    required this.spaceId,
    required this.name,
    required this.type,
    required this.isDefault,
  });
  final String id;
  final String spaceId;
  final String name;
  final TransactionType type;
  final bool isDefault;
}
