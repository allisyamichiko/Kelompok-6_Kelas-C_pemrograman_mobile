import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/features/dashboard/screens/main_shell.dart';

void main() {
  testWidgets('main navigation exposes Beranda, Project, Ide, Tugas, and Tim', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: MainShell())));

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Project'), findsOneWidget);
    expect(find.text('Ide'), findsOneWidget);
    expect(find.text('Tugas'), findsOneWidget);
    expect(find.text('Tim'), findsOneWidget);
  });

  testWidgets('Ide destination opens the idea generator intro', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: MainShell())));

    await tester.tap(find.text('Ide'));
    await tester.pumpAndSettle();

    expect(find.text('Temukan Ide'), findsOneWidget);
    expect(find.text('Bingung Mau Buat Project Apa?'), findsOneWidget);
  });
}
