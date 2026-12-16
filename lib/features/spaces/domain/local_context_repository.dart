import 'package:luxcie/features/spaces/domain/local_context.dart';

abstract interface class LocalContextRepository {
  Stream<LocalContext> watchContext();
}
