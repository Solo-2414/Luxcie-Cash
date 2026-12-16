import 'dart:async';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/data/local/app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'luxcie'));
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final databaseReadyProvider = FutureProvider<void>((ref) {
  return ref.watch(databaseProvider).initialize();
});
