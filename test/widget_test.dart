import 'package:flutter_test/flutter_test.dart';
import 'package:luxcie/app/app.dart';

void main() {
  testWidgets('The starter app renders', (tester) async {
    await tester.pumpWidget(const MainApp());
    expect(find.text('Hello World!'), findsOneWidget);
  });
}
