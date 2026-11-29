import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/features/auth/screens/welcome_screen.dart';

void main() {
  testWidgets('opening screen shows only the app name', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('Teamly'), findsOneWidget);
    expect(find.text('Kolaborasi & Manajemen Tugas Modern'), findsNothing);
    expect(find.byIcon(Icons.rocket_launch_rounded), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
