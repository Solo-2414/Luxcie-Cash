import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/features/home/presentation/home_screen.dart';
import 'package:luxcie/features/home/presentation/theme_preview_screen.dart';
import 'package:luxcie/features/transactions/presentation/transaction_entry_screen.dart';
import 'package:luxcie/features/wallets/presentation/wallet_form_screen.dart';
import 'package:luxcie/features/wallets/presentation/wallets_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/transactions/new',
        builder: (context, state) => const TransactionEntryScreen(),
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        builder: (context, state) =>
            TransactionEntryScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/wallets',
        builder: (context, state) => const WalletsScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const WalletFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                WalletFormScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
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
