import 'package:drift/native.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/data/local/app_database.dart';
import 'package:luxcie/data/local/daos/ledger_dao.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:uuid/uuid.dart';

RepositoryFailure _mapFailure(Object error) {
  if (error is RepositoryFailure) return error;
  if (error is SqliteException && error.message.contains('integer overflow')) {
    return const MoneyOverflowFailure();
  }
  return const StorageFailure();
}

Future<T> readLocal<T>(Future<T> Function() read) async {
  try {
    return await read();
  } on Exception catch (error) {
    throw _mapFailure(error);
  }
}

Stream<T> watchLocal<T>(Stream<T> stream) =>
    stream.handleError((Object error) => throw _mapFailure(error));

T requireRow<T extends Object>(T? row) =>
    row ?? (throw const NotFoundFailure());

String checkedName(String input) {
  final name = input.trim();
  if (name.isEmpty) throw const ValidationFailure('A name is required.');
  return name;
}

abstract base class ScopedRepository {
  ScopedRepository(AppDatabase db, LocalContext context, this._clock)
    : dao = LedgerDao(db, context.space.id, context.user.id);

  final LedgerDao dao;
  final Clock _clock;
  String get userId => dao.userId;
  String get spaceId => dao.spaceId;
  String newId() => const Uuid().v4();

  // Never trust a cached role. The lookup, permission checks and mutation
  // share one database transaction and one timestamp.
  Future<T> write<T>(Future<T> Function(SpaceRole role, DateTime now) action) =>
      readLocal(
        () => dao.transaction(() async {
          final role = await dao.role();
          if (role == null) throw const PermissionDeniedFailure();
          return action(SpaceRole.values.byName(role), _clock().toUtc());
        }),
      );

  void authorize(
    SpaceRole role,
    Visibility visibility, {
    String? creator,
    bool deleting = false,
  }) {
    final own = creator == null || creator == userId;
    if (visibility == Visibility.private) {
      if (!own) throw const PermissionDeniedFailure();
      return;
    }
    if (role == SpaceRole.viewer ||
        (deleting && role == SpaceRole.editor && !own)) {
      throw const PermissionDeniedFailure();
    }
  }
}
