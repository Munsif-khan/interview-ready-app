import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The default counter test used a class (MyApp) that this app does not have.
// A full app test needs Firebase, so this is a small safe check that the test setup works.
void main() {
  testWidgets('material app builds', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('Interview Ready'))));
    expect(find.text('Interview Ready'), findsOneWidget);
  });
}
