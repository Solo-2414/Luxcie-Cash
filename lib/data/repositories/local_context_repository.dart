import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/data/local/app_database.dart' show AppDatabase;
import 'package:luxcie/data/local/daos/ledger_dao.dart';
import 'package:luxcie/data/repositories/scoped_repository.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/spaces/domain/local_context_repository.dart';

final class DriftLocalContextRepository implements LocalContextRepository {
  DriftLocalContextRepository(AppDatabase db) : _dao = LocalContextDao(db);
  final LocalContextDao _dao;

  @override
  Stream<LocalContext> watchContext() => watchLocal(
    _dao.watchContext().map((rows) {
      // A missing or ambiguous local identity must never select an arbitrary member.
      if (rows.length != 1) throw const PermissionDeniedFailure();
      final row = rows.single;
      return LocalContext(
        user: LocalUser(id: row.userId, displayName: row.displayName),
        // The localContext query only selects spaces WHERE s.is_hidden.
        space: Space(
          id: row.spaceId,
          name: row.name,
          currency: row.currency,
          isHidden: true,
        ),
        role: SpaceRole.values.byName(row.role),
      );
    }),
  );
}
