import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luxcie/app/router.dart';
import 'package:material_ui/material_ui.dart';

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Luxcie',
      debugShowCheckedModeBanner: false,
      darkTheme: ThemeData.dark(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
