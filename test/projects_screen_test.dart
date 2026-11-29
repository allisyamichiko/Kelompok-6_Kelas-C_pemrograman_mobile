import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/features/projects/screens/projects_screen.dart';

void main() {
  testWidgets('projects page does not show hard-coded sample projects', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ProjectsScreen()),
      ),
    );

    expect(find.text('Website Redesign'), findsNothing);
    expect(find.text('Mobile App'), findsNothing);
    expect(find.text('Campus Event'), findsNothing);
  });
}
