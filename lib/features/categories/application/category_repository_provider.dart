import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/data/repositories/category_repository.dart';
import 'package:luxcie/features/categories/domain/category_repository.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';

final categoryRepositoryProvider = FutureProvider<CategoryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final clock = ref.watch(clockProvider);
  return ref
      .watch(localContextProvider.future)
      .then((context) => DriftCategoryRepository(db, context, clock));
});
