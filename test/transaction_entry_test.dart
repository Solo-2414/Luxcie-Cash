import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/app/app.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:material_ui/material_ui.dart' hide Visibility;

import 'data/repositories/ledger_fixture.dart';

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.pumpAndSettle();
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> launch(WidgetTester tester, LedgerFixture f) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(f.database),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 16, 23)),
        ],
        child: const MainApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> add(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'save, edit, cancel deletion, delete and undo update visible balances',
    (tester) async {
      final f = LedgerFixture();
      await tester.runAsync(f.initialize);
      try {
        await launch(tester, f);
        await tap(tester, 'Wallets');
        await add(tester);
        final amount = find.byType(TextFormField).first;
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Salary'), findsNothing);
        await tester.enterText(amount, '0');
        await tap(tester, 'Save transaction');
        expect(find.text('Enter an amount greater than zero.'), findsOneWidget);
        await tester.enterText(amount, '1.234');
        await tester.pumpAndSettle();
        expect(find.text('Use at most two decimal places.'), findsOneWidget);
        await tester.enterText(amount, '12.50');
        await tap(tester, 'Food');
        await tap(tester, 'Income');
        expect(find.text('Food'), findsNothing);
        await tap(tester, 'Save transaction');
        expect(find.text('Choose a category.'), findsOneWidget);
        await tap(tester, 'Salary');
        await tester.enterText(find.byType(TextFormField).last, 'December');
        await tap(tester, 'Save transaction');
        expect(find.text('₱12.50'), findsOneWidget);
        final saved = (await tester.runAsync(
          () => f.owner.transactions.watchTransactions().first,
        ))!;
        expect(saved.single.date, '2026-12-16');
        expect(saved.single.paidBy, f.owner.id);
        expect(saved.single.visibilityOverride, isNull);
        await tap(tester, 'Edit');
        expect(find.text('December'), findsOneWidget);
        expect(find.text('12.50'), findsOneWidget);
        await tester.enterText(amount, '8.75');
        await tap(tester, 'Save changes');
        expect(find.text('₱8.75'), findsOneWidget);
        await tap(tester, 'Edit');
        await tap(tester, 'Delete transaction');
        await tap(tester, 'Cancel');
        await tap(tester, 'Delete transaction');
        await tap(tester, 'Delete');
        expect(find.text('₱0.00'), findsOneWidget);
        await tap(tester, 'Undo');
        expect(find.text('₱8.75'), findsOneWidget);
        expect(
          (await tester.runAsync(
            () => f.owner.transactions.watchTransactions().first,
          ))!.single.id,
          saved.single.id,
        );
        await add(tester);
        expect(find.text('Salary'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        addTearDown(f.database.close);
      }
    },
  );

  testWidgets(
    'picker excludes archived wallets and remembers the last saved wallet',
    (tester) async {
      final f = LedgerFixture();
      await tester.runAsync(() async {
        await f.initialize();
        final wallets = f.owner.wallets;
        await wallets.create(name: 'Savings', visibility: Visibility.private);
        final old = await wallets.create(
          name: 'Old',
          visibility: Visibility.private,
        );
        await wallets.archive(old.id);
      });
      try {
        await launch(tester, f);
        await add(tester);
        await tester.enterText(find.byType(TextFormField).first, '3');
        await tap(tester, 'Food');
        await tap(tester, 'Cash');
        expect(find.text('Old'), findsNothing);
        await tester.tap(find.text('Savings').last);
        await tester.pumpAndSettle();
        await tap(tester, 'Date');
        await tap(tester, '15');
        await tap(tester, 'OK');
        await tap(tester, 'Save transaction');
        final saved = await tester.runAsync(
          () => f.owner.transactions.watchTransactions().first,
        );
        expect(saved!.single.date, '2026-12-15');
        await add(tester);
        expect(find.text('Savings').hitTestable(), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap(tester, 'Wallets');
        expect(find.text('-₱3.00'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        addTearDown(f.database.close);
      }
    },
  );

  testWidgets(
    'Home empty state creates first wallet in dark mode with large text',
    (tester) async {
      final f = LedgerFixture();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      try {
        await launch(tester, f);
        await add(tester);
        await tap(tester, 'Create wallet');
        await tester.enterText(find.byType(TextFormField).first, 'Pocket');
        await tap(tester, 'Create wallet');
        expect(find.text('Food'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).first, '5');
        await tap(tester, 'Food');
        await tap(tester, 'Save transaction');
        expect(find.text('Transaction saved'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        addTearDown(f.database.close);
      }
    },
  );
}
