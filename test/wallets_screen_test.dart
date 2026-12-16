import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/app/app.dart';
import 'package:luxcie/data/local/app_database.dart' show AppDatabase;
import 'package:luxcie/data/local/database_provider.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';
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

  Future<void> open(
    WidgetTester tester,
    AppDatabase database, {
    LocalContext? local,
  }) async {
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          if (local != null)
            localContextProvider.overrideWith((ref) => Stream.value(local)),
        ],
        child: const MainApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Wallets');
    await tap(tester, 'Create wallet');
  }

  testWidgets('new wallet shows zero as a hint and saves blank as zero', (
    tester,
  ) async {
    await open(tester, AppDatabase(NativeDatabase.memory()));
    final balance = tester.widget<TextField>(find.byType(TextField).last);
    expect(balance.controller!.text, isEmpty);
    expect(balance.decoration!.hintText, '0.00');
    await tester.enterText(find.byType(TextFormField).first, 'Cash box');
    await tap(tester, 'Create wallet');
    expect(find.text('₱0.00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('editing after a failed save clears stale feedback', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await open(tester, db);
    await db.customStatement('''
      CREATE TEMP TRIGGER fail_wallet_save BEFORE INSERT ON wallets
      BEGIN SELECT RAISE(ABORT, 'simulated write failure'); END
    ''');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Cash');
    await tap(tester, 'Create wallet');
    const failure = 'Could not save changes. Try again.';
    expect(find.text(failure), findsOneWidget);
    await tester.enterText(fields.last, '12.345');
    await tester.pumpAndSettle();
    expect(find.text(failure), findsNothing);
    expect(find.text('Use at most two decimal places.'), findsOneWidget);
    await tester.enterText(fields.last, '12.34');
    await tester.pump();
    expect(tester.state<FormFieldState<String>>(fields.last).hasError, isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Use at most two decimal places.'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Personal wallet validates, saves, edits, archives and restores',
    (tester) async {
      await open(tester, AppDatabase(NativeDatabase.memory()));
      expect(find.text('Visibility'), findsNothing);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.last, '12.');
      await tap(tester, 'Create wallet');
      expect(find.text('Enter a wallet name.'), findsOneWidget);
      expect(find.text('Add digits after the decimal point.'), findsOneWidget);
      await tester.enterText(fields.last, '1,23,4');
      await tester.pumpAndSettle();
      expect(
        find.text('Group digits in threes, as in 1,234.50.'),
        findsOneWidget,
      );
      expect(find.text('Add digits after the decimal point.'), findsNothing);
      await tester.enterText(fields.first, 'Pocket');
      await tester.enterText(fields.last, '92233720368547758.08');
      await tester.pumpAndSettle();
      expect(find.text('Amount exceeds the supported range.'), findsOneWidget);
      await tap(tester, 'Create wallet');
      expect(find.text('New wallet'), findsOneWidget);
      await tester.enterText(fields.last, '1,234.5');
      await tester.pumpAndSettle();
      expect(find.text('Amount exceeds the supported range.'), findsNothing);
      await tap(tester, 'Cash');
      await tap(tester, 'Create wallet');
      expect(find.text('₱1,234.50'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      await tap(tester, 'Pocket');
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        '1,234.50',
      );
      expect(find.text('Visibility'), findsNothing);
      await tester.enterText(fields.first, 'Savings');
      await tester.enterText(fields.last, '1.234');
      await tap(tester, 'Save changes');
      expect(find.text('Wallet details'), findsOneWidget);
      expect(find.text('Use at most two decimal places.'), findsOneWidget);
      await tester.enterText(fields.last, '-.50');
      await tester.pumpAndSettle();
      expect(find.text('Use at most two decimal places.'), findsNothing);
      await tap(tester, 'Bank');
      await tap(tester, 'Save changes');
      expect(find.text('Bank'), findsOneWidget);
      expect(find.text('-₱0.50'), findsOneWidget);
      await tap(tester, 'Savings');
      await tap(tester, 'Archive wallet');
      expect(find.text('Archived'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
      await tap(tester, 'Savings');
      await tap(tester, 'Restore wallet');
      expect(find.text('Archived'), findsNothing);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('-₱0.50'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'visible Space allows sharing only at creation in large dark UI',
    (tester) async {
      final fixture = LedgerFixture();
      final local = await tester.runAsync(() async {
        await fixture.initialize();
        return (await fixture.otherSpace()).context;
      });
      expect(local, isNotNull);
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.dark;
      platform.textScaleFactorTestValue = 2;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      await open(tester, fixture.database, local: local);
      await tester.enterText(find.byType(TextFormField).first, 'Trip');
      await tap(tester, 'Shared');
      await tap(tester, 'Create wallet');
      expect(find.byIcon(Icons.people_outline), findsOneWidget);
      await tap(tester, 'Trip');
      expect(find.text('Visibility'), findsNothing);
      expect(find.text('Shared'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
