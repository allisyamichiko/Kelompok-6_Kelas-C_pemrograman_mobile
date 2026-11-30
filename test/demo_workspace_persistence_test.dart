import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:teamly_flutter/core/network/api_client.dart';
import 'package:teamly_flutter/core/state/teamly_provider.dart';
import 'package:teamly_flutter/core/storage/teamly_local_database.dart';
import 'package:teamly_flutter/core/storage/token_storage.dart';
import 'package:teamly_flutter/features/auth/repositories/auth_repository.dart';

class _MemoryTokenStorage extends TokenStorage {
  String? token;
  Map<String, dynamic>? user;

  @override
  Future<String?> read() async => token;

  @override
  Future<Map<String, dynamic>?> readUser() async => user;

  @override
  Future<void> save(String value) async => token = value;

  @override
  Future<void> saveUser(Map<String, dynamic> value) async => user = value;

  @override
  Future<void> clearWorkspaceCache() async {}

  @override
  Future<String?> readApiBaseUrl() async => null;
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('demo workspace changes persist when switching between demo accounts',
      () async {
    final directory = await Directory.systemTemp.createTemp('teamly-state-test');
    final database = SqliteTeamlyLocalDatabase(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => directory.path,
    );
    final storage = _MemoryTokenStorage();
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        teamlyLocalDatabaseProvider.overrideWithValue(database),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await database.close();
      await directory.delete(recursive: true);
    });

    while (!container.read(teamlyProvider).initialized) {
      await Future<void>.delayed(Duration.zero);
    }

    final auth = AuthRepository(
      ApiClient(tokenStorage: storage),
      storage,
      localDatabase: database,
      demoManagerPassword: 'manager-test-password',
      demoMemberPassword: 'member-test-password',
    );
    final manager = await auth.loginDemo(
      email: 'admin@teamly.com',
      password: 'manager-test-password',
    );
    final notifier = container.read(teamlyProvider.notifier);
    await notifier.setAuthenticatedSession(manager.token, manager.user);

    final initialTask = container.read(teamlyProvider).currentTasks.first;
    await notifier
        .updateTask(initialTask.copyWith(title: 'Task title saved by manager'));
    final member = await auth.loginDemo(
      email: 'nafaucha@gmail.com',
      password: 'member-test-password',
    );
    await notifier.setAuthenticatedSession(member.token, member.user);

    final memberState = container.read(teamlyProvider);
    expect(memberState.isProjectLeader, isFalse);
    expect(memberState.currentTasks.first.title, 'Task title saved by manager');

    final memberTask = memberState.currentTasks.first;
    expect(
      await notifier
          .updateTask(memberTask.copyWith(title: 'Unauthorized edit')),
      'Hanya Project Manager yang dapat mengubah tugas.',
    );
    await notifier.addComment(memberTask, 'Feedback anggota');

    await notifier.setAuthenticatedSession(manager.token, manager.user);
    final managerState = container.read(teamlyProvider);
    expect(managerState.isProjectLeader, isTrue);
    expect(
        managerState.currentTasks.first.title, 'Task title saved by manager');
    expect(managerState.currentTasks.first.comments.single.text,
        'Feedback anggota');

    final localAccount = await database.registerLocalAccount(
      name: 'Local Manager',
      email: 'local.manager@example.com',
      password: 'local-test-password',
    );
    final localToken = 'local_account_${localAccount.id}';
    await notifier.setAuthenticatedSession(localToken, localAccount);
    await notifier.createProject(name: 'Local SQLite Project');

    await notifier.setAuthenticatedSession(manager.token, manager.user);
    expect(
      container.read(teamlyProvider).projects,
      hasLength(1),
    );
    await notifier.setAuthenticatedSession(localToken, localAccount);
    expect(
      container
          .read(teamlyProvider)
          .projects
          .map((project) => project.name),
      contains('Local SQLite Project'),
    );
  });
}
