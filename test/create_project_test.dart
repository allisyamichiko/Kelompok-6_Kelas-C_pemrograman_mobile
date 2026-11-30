import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/core/state/teamly_provider.dart';
import 'package:teamly_flutter/core/storage/teamly_local_database.dart';
import 'package:teamly_flutter/core/storage/token_storage.dart';
import 'package:teamly_flutter/features/dashboard/screens/dashboard_screen.dart';
import 'package:teamly_flutter/features/projects/screens/projects_screen.dart';
import 'package:teamly_flutter/shared/models/teamly_models.dart';

class _MemoryTokenStorage extends TokenStorage {
  String? token;
  Map<String, dynamic>? user;
  Map<String, dynamic>? workspace;

  @override
  Future<String?> read() async => token;

  @override
  Future<Map<String, dynamic>?> readUser() async => user;

  @override
  Future<String?> readApiBaseUrl() async => null;

  @override
  Future<void> save(String value) async => token = value;

  @override
  Future<void> saveUser(Map<String, dynamic> value) async => user = value;

  @override
  Future<Map<String, dynamic>?> readDemoWorkspaceCache() async {
    return workspace;
  }

  @override
  Future<void> saveDemoWorkspaceCache(Map<String, dynamic> data) async {
    workspace = data;
  }

  @override
  Future<void> clearWorkspaceCache() async {}

  @override
  Future<void> saveWorkspaceCache(Map<String, dynamic> data) async {
    workspace = data;
  }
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

Future<ProviderContainer> _managerContainer(WidgetTester tester) async {
  final storage = _MemoryTokenStorage();
  final database = _MemoryTeamlyLocalDatabase();
  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      teamlyLocalDatabaseProvider.overrideWithValue(database),
    ],
  );
  addTearDown(container.dispose);

  for (var i = 0; i < 10 && !container.read(teamlyProvider).initialized; i++) {
    await tester.pump();
  }
  await container.read(teamlyProvider.notifier).setAuthenticatedSession(
        'local_test_manager',
        const UserModel(
          id: 2,
          name: 'Admin Teamly',
          email: 'admin@teamly.com',
          role: 'Project Manager',
        ),
      );
  return container;
}

void main() {
  testWidgets('dashboard project creation closes without framework errors',
      (tester) async {
    final container = await _managerContainer(tester);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: DashboardScreen(onNavigateTab: _ignoreTab),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat Manual'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextField).first, 'Project Dashboard Baru');
    await tester.tap(find.text('Simpan Project'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      container.read(teamlyProvider).projects.map((project) => project.name),
      contains('Project Dashboard Baru'),
    );
    expect(container.read(teamlyProvider).currentDocs, isEmpty);
  });

  testWidgets('projects page creation closes without framework errors',
      (tester) async {
    final container = await _managerContainer(tester);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ProjectsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buat project'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Project Baru');
    await tester.tap(find.text('Buat Project'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      container.read(teamlyProvider).projects.map((project) => project.name),
      contains('Project Baru'),
    );
    expect(container.read(teamlyProvider).currentDocs, isEmpty);
  });
}

void _ignoreTab(int _) {}
