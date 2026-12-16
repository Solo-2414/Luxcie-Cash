import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';
part 'seed.dart';

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await transaction(() async {
        await migrator.createAll();
        await _seedLocalSpace(this);
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  /// Drift opens lazily. Wait for schema creation and seeding on first launch.
  Future<void> initialize() async {
    await customSelect('SELECT 1').getSingle();
  }
}
