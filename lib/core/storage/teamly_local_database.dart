import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../shared/models/teamly_models.dart';

abstract interface class TeamlyLocalDatabase {
  Future<UserModel?> getDemoAccount(String email);
  Future<Map<String, dynamic>?> readDemoWorkspace();
  Future<void> saveDemoWorkspace(Map<String, dynamic> workspace);
}

class SqliteTeamlyLocalDatabase implements TeamlyLocalDatabase {
  SqliteTeamlyLocalDatabase({
    DatabaseFactory? factory,
    Future<String> Function()? databasePathProvider,
  })  : _factory = factory ?? databaseFactory,
        _databasePathProvider = databasePathProvider ?? getDatabasesPath;

  static const _databaseName = 'teamly.db';
  static const _workspaceKey = 'demo_workspace';

  final DatabaseFactory _factory;
  final Future<String> Function() _databasePathProvider;
  Future<Database>? _database;

  Future<Database> get _db => _database ??= _openDatabase();

  Future<Database> _openDatabase() async {
    final directory = await _databasePathProvider();
    return _factory.openDatabase(
      path.join(directory, _databaseName),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE demo_accounts (
              id INTEGER PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              role TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE workspace_cache (
              cache_key TEXT PRIMARY KEY,
              payload TEXT NOT NULL
            )
          ''');
        },
        onOpen: (db) async {
          await db.insert(
            'demo_accounts',
            {
              'id': 1,
              'name': 'Nahda Fauziah Chaidir',
              'email': 'nafaucha@gmail.com',
              'role': 'Frontend Developer',
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          await db.insert(
            'demo_accounts',
            {
              'id': 2,
              'name': 'Admin Teamly',
              'email': 'admin@teamly.com',
              'role': 'Project Manager',
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        },
      ),
    );
  }

  @override
  Future<UserModel?> getDemoAccount(String email) async {
    final db = await _db;
    final rows = await db.query(
      'demo_accounts',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserModel.fromJson(rows.first);
  }

  @override
  Future<Map<String, dynamic>?> readDemoWorkspace() async {
    final db = await _db;
    final rows = await db.query(
      'workspace_cache',
      columns: ['payload'],
      where: 'cache_key = ?',
      whereArgs: [_workspaceKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final decoded = jsonDecode(rows.first['payload']! as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Data workspace lokal tidak valid.');
    }
    return decoded;
  }

  @override
  Future<void> saveDemoWorkspace(Map<String, dynamic> workspace) async {
    final db = await _db;
    await db.insert(
      'workspace_cache',
      {'cache_key': _workspaceKey, 'payload': jsonEncode(workspace)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> close() async {
    final database = _database;
    if (database == null) return;
    await (await database).close();
    _database = null;
  }
}
