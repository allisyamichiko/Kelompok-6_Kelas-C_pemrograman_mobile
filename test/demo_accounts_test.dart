import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:teamly_flutter/core/network/api_client.dart';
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
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('SQLite seeds demo accounts with manager/member roles and persists data',
      () async {
    final directory = await Directory.systemTemp.createTemp('teamly-db-test');
    final database = SqliteTeamlyLocalDatabase(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => directory.path,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    final member = await database.getDemoAccount('NAFAUCHA@gmail.com');
    final manager = await database.getDemoAccount('admin@teamly.com');

    expect(member?.id, 1);
    expect(member?.role, 'Frontend Developer');
    expect(manager?.id, 2);
    expect(manager?.role, 'Project Manager');

    await database.saveDemoWorkspace({'projects': ['persisted']});
    final reopenedDatabase = SqliteTeamlyLocalDatabase(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => directory.path,
    );
    addTearDown(reopenedDatabase.close);
    expect(
      await reopenedDatabase.readDemoWorkspace(),
      {'projects': ['persisted']},
    );
  });

  test('demo credentials only fall back when the backend is unavailable',
      () async {
    final directory = await Directory.systemTemp.createTemp('teamly-auth-test');
    final database = SqliteTeamlyLocalDatabase(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => directory.path,
    );
    final storage = _MemoryTokenStorage();
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    final api = ApiClient(tokenStorage: storage)
      ..dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            ),
          ),
        ),
      );
    final repository = AuthRepository(
      api,
      storage,
      localDatabase: database,
      demoManagerPassword: 'manager-test-password',
      demoMemberPassword: 'member-test-password',
    );

    final manager = await repository.loginWithOfflineDemoFallback(
      email: 'admin@teamly.com',
      password: 'manager-test-password',
    );
    expect(manager.user.role, 'Project Manager');
    expect(manager.token, 'local_demo_2');

    final member = await repository.loginWithOfflineDemoFallback(
      email: 'nafaucha@gmail.com',
      password: 'member-test-password',
    );
    expect(member.user.role, 'Frontend Developer');
    expect(member.token, 'local_demo_1');

    await expectLater(
      repository.loginDemo(
        email: 'admin@teamly.com',
        password: 'incorrect',
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
