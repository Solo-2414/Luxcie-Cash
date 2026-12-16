import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/widgets/money_input.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final field = find.byType(TextFormField);
  Future<void> mount(
    WidgetTester tester, {
    bool allowNegative = false,
    bool requirePositive = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            child: MoneyInput(
              label: 'Amount',
              allowNegative: allowNegative,
              requirePositive: requirePositive,
              onSaved: (_) => fail('Unexpected save'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> enter(WidgetTester tester, String value) async {
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'changing invalid input updates the live error and correcting clears it',
    (tester) async {
      await mount(tester);
      const invalid = 'Enter a valid amount, such as 1,234.50.';
      const precision = 'Use at most two decimal places.';
      for (final entry in {
        'abc': invalid,
        '1,23,4': 'Group digits in threes, as in 1,234.50.',
        '12.': 'Add digits after the decimal point.',
        '12.345': precision,
      }.entries) {
        await enter(tester, entry.key);
        expect(
          tester.state<FormFieldState<String>>(field).errorText,
          entry.value,
        );
        expect(
          tester.getSemantics(find.text(entry.value)),
          isSemantics(label: entry.value, isLiveRegion: true),
        );
      }
      expect(find.text(invalid), findsNothing);
      await enter(tester, '₱1,234.50');
      expect(find.text(precision), findsNothing);
      expect(find.bySemanticsLabel(precision), findsNothing);
      expect(tester.state<FormFieldState<String>>(field).hasError, isFalse);
    },
  );

  testWidgets('empty is quiet until interaction and required on save', (
    tester,
  ) async {
    await mount(tester);
    const message = 'Enter an amount.';
    expect(find.text(message), findsNothing);
    expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    await enter(tester, '1');
    expect(find.text(message), findsNothing);
    await enter(tester, '');
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('nonnegative mode accepts zero and rejects negatives', (
    tester,
  ) async {
    await mount(tester);
    await enter(tester, '-.01');
    expect(find.text('Negative amounts are not allowed.'), findsOneWidget);
    await enter(tester, '0');
    expect(tester.state<FormFieldState<String>>(field).hasError, isFalse);
  });

  testWidgets('positive mode rejects negative and zero amounts', (
    tester,
  ) async {
    await mount(tester, requirePositive: true);
    for (final value in ['-1', '0.00']) {
      await enter(tester, value);
      expect(find.text('Enter an amount greater than zero.'), findsOneWidget);
    }
    await enter(tester, '.01');
    expect(tester.state<FormFieldState<String>>(field).hasError, isFalse);
  });

  testWidgets('signed amounts save as Money', (tester) async {
    Money? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            child: MoneyInput(
              label: 'Balance',
              allowNegative: true,
              onSaved: (value) => saved = value,
            ),
          ),
        ),
      ),
    );
    await enter(tester, '-1,000.5');
    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isTrue);
    form.save();
    expect(saved, Money.parse('-1000.50'));
  });
}
