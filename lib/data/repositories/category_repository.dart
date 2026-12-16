import 'package:drift/drift.dart' show Value;
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/data/local/app_database.dart' as db;
import 'package:luxcie/data/repositories/scoped_repository.dart';
import 'package:luxcie/features/categories/domain/category.dart';
import 'package:luxcie/features/categories/domain/category_repository.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';

final class DriftCategoryRepository extends ScopedRepository
    implements CategoryRepository {
  DriftCategoryRepository(super.db, super.context, super.clock);

  Category _model(db.Category row) => Category(
    id: row.id,
    spaceId: row.spaceId,
    name: row.name,
    type: TransactionType.values.byName(row.type),
    isDefault: row.isDefault,
  );

  @override
  Stream<List<Category>> watchCategories({TransactionType? type}) =>
      watchLocal(dao.categories(type: type?.name).map(_model).watch());

  Future<db.Category> _row(String id) async =>
      requireRow(await dao.categories(id: id).getSingleOrNull());

  @override
  Future<Category> getById(String id) =>
      readLocal(() async => _model(await _row(id)));

  @override
  Future<Category> create({
    required String name,
    required TransactionType type,
  }) => write((role, now) async {
    authorize(role, Visibility.shared);
    final id = newId();
    await dao.insertCategory(
      db.CategoriesCompanion.insert(
        id: id,
        spaceId: spaceId,
        name: checkedName(name),
        type: type.name,
        createdAt: Value(now),
        updatedAt: Value(now),
        createdBy: userId,
        updatedBy: userId,
      ),
    );
    return _model(await _row(id));
  });

  @override
  Future<Category> update(String id, {required String name}) =>
      write((role, now) async {
        authorize(role, Visibility.shared);
        await _row(id);
        await dao.changeCategory(
          id,
          db.CategoriesCompanion(
            name: Value(checkedName(name)),
            updatedAt: Value(now),
            updatedBy: Value(userId),
          ),
        );
        return _model(await _row(id));
      });

  @override
  Future<void> delete(String id) => write((role, now) async {
    final row = await _row(id);
    authorize(role, Visibility.shared, creator: row.createdBy, deleting: true);
    if (await dao.categoryInUse(id)) throw const InUseFailure();
    await dao.changeCategory(
      id,
      db.CategoriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        updatedBy: Value(userId),
      ),
    );
  });
}
