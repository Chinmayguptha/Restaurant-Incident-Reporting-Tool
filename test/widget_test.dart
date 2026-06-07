import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant_incident_tool/screens/setup/setup_screen.dart';

void main() {
  testWidgets('Setup screen renders when Supabase is not configured',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SetupScreen());
    await tester.pumpAndSettle();

    expect(find.textContaining('Free Setup'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_queue), findsOneWidget);
  });
}
