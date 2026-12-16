import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/app/router.dart';
import 'package:luxcie/app/theme/app_theme.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:material_ui/material_ui.dart';

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final databaseReady = ref.watch(databaseReadyProvider);
    return MaterialApp.router(
      title: 'Luxcie',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => databaseReady.when(
        data: (_) => child!,
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => const Scaffold(
          body: Center(
            child: Text(
              'Could not open local data. Restart Luxcie to try again.',
            ),
          ),
        ),
      ),
    );
  }
}
