import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/app/app.dart';
import 'package:luxcie/data/local/app_database.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> launchApp(WidgetTester tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MainApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('The app opens Home at / inside ProviderScope', (tester) async {
    await launchApp(tester);

    final home = find.byType(HomeScreen);
    expect(home, findsOneWidget);
    expect(
      find.ancestor(of: home, matching: find.byType(ProviderScope)),
      findsOneWidget,
    );
    expect(GoRouterState.of(tester.element(home)).uri.path, '/');
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Home supports large text in dark mode', (tester) async {
    final platform = tester.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.textScaleFactorTestValue = 2;
    addTearDown(platform.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await launchApp(tester);

    final context = tester.element(find.text('Home'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(16), 32);
    expect(tester.takeException(), isNull);
  });

  testWidgets('debug preview opens from Home and keeps theme changes local', (
    tester,
  ) async {
    await launchApp(tester);
    await tester.tap(find.text('Theme preview'));
    await tester.pumpAndSettle();
    expect(
      GoRouterState.of(tester.element(find.text('Total balance'))).uri.path,
      '/preview',
    );
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Total balance'))).brightness,
      Brightness.dark,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Home'))).brightness,
      Brightness.light,
    );
  });
}
