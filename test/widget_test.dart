import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/features/home/presentation/home_screen.dart';
import 'package:luxcie/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('The app opens Home at / inside ProviderScope', (tester) async {
    app.main();
    await tester.pumpAndSettle();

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

    app.main();
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Home'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(16), 32);
    expect(tester.takeException(), isNull);
  });
}
