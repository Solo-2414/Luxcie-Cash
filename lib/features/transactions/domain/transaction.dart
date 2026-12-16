import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

/// A complete set of editable values. Dates are calendar days (YYYY-MM-DD).
/// Specify the override explicitly so an edit cannot silently clear it.
final class TransactionDraft {
  const TransactionDraft({
    required this.walletId,
    required this.categoryId,
    required this.amount,
    required this.type,
    required this.date,
    required this.visibilityOverride,
    this.note,
    this.paidBy,
  });
  final String walletId;
  final String categoryId;
  final Money amount;
  final TransactionType type;
  final String date;
  final Visibility? visibilityOverride;
  final String? note;
  final String? paidBy;
}

final class Transaction {
  const Transaction({
    required this.id,
    required this.spaceId,
    required this.createdBy,
    required this.walletId,
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.type,
    required this.date,
    required this.paidBy,
    required this.effectiveVisibility,
    this.visibilityOverride,
    this.note,
  });
  final String id;
  final String spaceId;
  final String createdBy;
  final String walletId;
  final String categoryId;
  final String categoryName;
  final Money amount;
  final TransactionType type;
  final String date;
  final String paidBy;
  final Visibility effectiveVisibility;
  final Visibility? visibilityOverride;
  final String? note;
}
