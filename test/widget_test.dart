import 'package:flutter_test/flutter_test.dart';
import 'package:apktest1/main.dart';

void main() {

  testWidgets(
    'My Teach app loads successfully',
    (WidgetTester tester) async {

      // BUILD APP
      await tester.pumpWidget(
        const MyApp(),
      );

      // CEK TEXT ADA
      expect(
        find.text('My Teach - Dashboard'),
        findsOneWidget,
      );

      expect(
        find.text('Hai, Pak/Bu Guru'),
        findsOneWidget,
      );
    },
  );
}