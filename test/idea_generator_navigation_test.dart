import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/features/idea_generator/screens/idea_generator_screen.dart';

void main() {
  testWidgets('survey navigation buttons stay on one row with equal widths',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: IdeaGeneratorScreen(onProjectCreated: _onProjectCreated),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Survey Ide'));
    await tester.pumpAndSettle();
    expect(find.text('Sebelumnya'), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton).first)
            .onPressed,
        isNull);
    _expectNavigationButtonsMatchWidth(tester);

    await tester.tap(find.text('Selanjutnya'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton).first)
            .onPressed,
        isNotNull);
    _expectNavigationButtonsMatchWidth(tester);

    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Langkah 1 dari 6'), findsOneWidget);
  });
}

void _expectNavigationButtonsMatchWidth(WidgetTester tester) {
  final previous = tester.getSize(find.byType(OutlinedButton).first);
  final next = tester.getSize(find.byType(FilledButton).first);
  expect(previous.width, closeTo(next.width, 0.1));
  expect(previous.height, closeTo(next.height, 0.1));
}

void _onProjectCreated() {}
