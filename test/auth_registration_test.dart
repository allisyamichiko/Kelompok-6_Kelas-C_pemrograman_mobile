import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/features/auth/screens/auth_screen.dart';

void main() {
  Future<void> pumpRegisterScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AuthScreen(initialMode: 'register')),
      ),
    );
  }

  testWidgets('registration asks the user to confirm their password', (tester) async {
    await pumpRegisterScreen(tester);

    expect(find.text('Konfirmasi Kata Sandi'), findsOneWidget);
  });

  testWidgets('registration rejects mismatched passwords before calling the API', (tester) async {
    await pumpRegisterScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Ayu');
    await tester.enterText(find.byType(TextField).at(1), 'ayu@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.enterText(find.byType(TextField).at(3), 'different123');
    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
  });

  testWidgets('registration rejects malformed email addresses', (tester) async {
    await pumpRegisterScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Ayu');
    await tester.enterText(find.byType(TextField).at(1), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.enterText(find.byType(TextField).at(3), 'password123');
    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Format email tidak valid.'), findsOneWidget);
  });
}
