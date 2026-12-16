import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/features/home/presentation/home_screen.dart';
import 'package:luxcie/features/home/presentation/theme_preview_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      // TODO-temporary: Remove the preview route after design review.
      if (kDebugMode)
        GoRoute(
          path: '/preview',
          builder: (context, state) => const ThemePreviewScreen(),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
