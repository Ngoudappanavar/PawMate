import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawmate/main.dart'; // Correctly importing your PawMate app

void main() {
  testWidgets('PawMate Registration UI Test', (WidgetTester tester) async {
    // 1. Build our app. 
    // We provide MyHomePage as the startScreen for the test environment.
    await tester.pumpWidget(const MyApp(startScreen: MyHomePage()));

    // 2. Look for the "REGISTRATION" header we defined in main.dart
    expect(find.text('REGISTRATION'), findsOneWidget);

    // 3. Verify that the "Owner Name" field is present
    expect(find.byType(TextField), findsAtLeastNWidgets(1));

    // 4. Check for the "Continue" button
    expect(find.text('Continue'), findsOneWidget);
  });
}