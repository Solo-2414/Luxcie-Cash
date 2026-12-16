sealed class RepositoryFailure implements Exception {
  const RepositoryFailure();
}

final class NotFoundFailure extends RepositoryFailure {
  const NotFoundFailure();
}

final class ValidationFailure extends RepositoryFailure {
  const ValidationFailure(this.message);
  final String message;
}

final class PermissionDeniedFailure extends RepositoryFailure {
  const PermissionDeniedFailure();
}

final class ArchivedWalletFailure extends RepositoryFailure {
  const ArchivedWalletFailure();
}

final class InUseFailure extends RepositoryFailure {
  const InUseFailure();
}

final class MoneyOverflowFailure extends RepositoryFailure {
  const MoneyOverflowFailure();
}

final class StorageFailure extends RepositoryFailure {
  const StorageFailure();
}
