import 'package:luxcie/features/categories/domain/category.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchCategories({TransactionType? type});
  Future<Category> getById(String id);
  Future<Category> create({
    required String name,
    required TransactionType type,
  });
  Future<Category> update(String id, {required String name});
  Future<void> delete(String id);
}
