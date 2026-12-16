import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/data/repositories/local_context_repository.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/spaces/domain/local_context_repository.dart';

final localContextRepositoryProvider = Provider<LocalContextRepository>(
  (ref) => DriftLocalContextRepository(ref.watch(databaseProvider)),
);

final localContextProvider = StreamProvider<LocalContext>(
  (ref) => ref.watch(localContextRepositoryProvider).watchContext(),
);

final currentUserProvider = Provider<AsyncValue<LocalUser>>(
  (ref) => ref.watch(localContextProvider).whenData((context) => context.user),
);

final activeSpaceProvider = Provider<AsyncValue<Space>>(
  (ref) => ref.watch(localContextProvider).whenData((context) => context.space),
);
