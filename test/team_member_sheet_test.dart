import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/core/state/teamly_provider.dart';
import 'package:teamly_flutter/core/storage/teamly_local_database.dart';
import 'package:teamly_flutter/core/storage/token_storage.dart';
import 'package:teamly_flutter/features/team/screens/team_screen.dart';
import 'package:teamly_flutter/shared/models/teamly_models.dart';

class _MemoryTokenStorage extends TokenStorage {
  String? token;
  Map<String, dynamic>? user;
  Map<String, dynamic>? workspace;

  @override
  Future<String?> readApiBaseUrl() async => null;

  @override
  Future<String?> read() async => token;

  @override
  Future<Map<String, dynamic>?> readUser() async => user;

  @override
  Future<void> save(String value) async => token = value;

  @override
  Future<void> saveUser(Map<String, dynamic> value) async => user = value;

  @override
  Future<Map<String, dynamic>?> readDemoWorkspaceCache() async => workspace;

  @override
  Future<void> saveDemoWorkspaceCache(Map<String, dynamic> data) async =>
      workspace = data;
}

class _MemoryTeamlyLocalDatabase implements TeamlyLocalDatabase {
  Map<String, dynamic>? workspace;

  @override
  Future<UserModel?> getDemoAccount(String email) async => null;

  @override
  Future<UserModel?> authenticateLocalAccount(
          String email, String password) async =>
      null;

  @override
  Future<UserModel> registerLocalAccount({
    required String name,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>?> readDemoWorkspace() async => workspace;

  @override
  Future<void> saveDemoWorkspace(Map<String, dynamic> value) async =>
      workspace = value;

  @override
  Future<Map<String, dynamic>?> readLocalWorkspace(int userId) async => null;

  @override
  Future<void> saveLocalWorkspace(
    int userId,
    Map<String, dynamic> value,
  ) async {}
}

void main() {
  testWidgets('adding a member closes the sheet without framework errors',
      (tester) async {
    final storage = _MemoryTokenStorage();
    final database = _MemoryTeamlyLocalDatabase();
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        teamlyLocalDatabaseProvider.overrideWithValue(database),
      ],
    );
    addTearDown(container.dispose);

    for (var i = 0;
        i < 10 && !container.read(teamlyProvider).initialized;
        i++) {
      await tester.pump();
    }
    await container.read(teamlyProvider.notifier).setAuthenticatedSession(
          'local_demo_2',
          const UserModel(
            id: 2,
            name: 'Admin Teamly',
            email: 'admin@teamly.com',
            role: 'Project Manager',
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TeamScreen()),
      ),
    );

    await tester.tap(find.byTooltip('Tambah Anggota'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField).first, 'new.member@example.com');
    await tester.tap(find.text('Tambah Anggota').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(container.read(teamlyProvider).currentMembers, hasLength(3));
  });
}
