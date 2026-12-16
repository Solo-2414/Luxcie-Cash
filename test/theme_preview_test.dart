import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/app/theme/app_colors.dart';
import 'package:luxcie/app/theme/app_theme.dart';
import 'package:luxcie/core/widgets/balance_card.dart';
import 'package:luxcie/features/home/presentation/theme_preview_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await inter.load();
  });

  Future<void> preview(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const ThemePreviewScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'amount signs, colors and tabular digits follow the preview theme',
    (tester) async {
      await preview(tester);
      for (final mode in ['Dark', 'Light', 'System']) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(find.byType(BalanceCard)));
        expect(
          theme.brightness,
          mode == 'Dark' ? Brightness.dark : Brightness.light,
        );
        final income = tester.widget<Text>(find.text('+₱25,000.00'));
        final expense = tester.widget<Text>(find.text('-₱1,234.50'));
        expect(income.style!.color, theme.colors.income);
        expect(expense.style!.color, theme.colorScheme.onSurface);
        expect(
          income.style!.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(income.style!.fontFamily, 'Inter');
        expect(find.text('₱0.00'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('₱48,250.75')).style!.color,
          theme.colors.onBalance,
        );
        expect(
          tester.widget<Text>(find.text('Total balance')).style!.color,
          theme.colors.onBalance,
        );
      }
      expect(find.bySemanticsLabel(RegExp('Shared')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('Private')), findsWidgets);
      await tester.enterText(find.byType(TextField), 'salary');
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsNothing);
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Clear search'));
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
    },
  );

  testWidgets(
    'preview switches to empty and back on a narrow screen with large text',
    (tester) async {
      await preview(tester);
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Show empty'));
      await tester.tap(find.text('Show empty'));
      await tester.pumpAndSettle();
      expect(find.text('No wallets yet.'), findsOneWidget);
      expect(find.text('₱0.00'), findsOneWidget);
      await tester.ensureVisible(find.text('Show examples'));
      await tester.tap(find.text('Show examples'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
