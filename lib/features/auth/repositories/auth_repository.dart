import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/storage/teamly_local_database.dart';
import '../../../shared/models/teamly_models.dart';

class AuthResult {
  const AuthResult({required this.token, required this.user});
  final String token;
  final UserModel user;
}

class RegisterResult {
  const RegisterResult({
    required this.message,
    required this.requiresVerification,
    this.auth,
  });
  final String message;
  final bool requiresVerification;
  final AuthResult? auth;
}

class AuthRepository {
  AuthRepository(
    this._client,
    this._storage, {
    TeamlyLocalDatabase? localDatabase,
    String? demoManagerPassword,
    String? demoMemberPassword,
  })  : _localDatabase = localDatabase ?? SqliteTeamlyLocalDatabase(),
        _demoManagerPassword =
            demoManagerPassword ?? _configuredManagerPassword,
        _demoMemberPassword = demoMemberPassword ?? _configuredMemberPassword;

  static const _configuredManagerPassword =
      String.fromEnvironment('TEAMLY_DEMO_MANAGER_PASSWORD');
  static const _configuredMemberPassword =
      String.fromEnvironment('TEAMLY_DEMO_MEMBER_PASSWORD');

  final ApiClient _client;
  final TokenStorage _storage;
  final TeamlyLocalDatabase _localDatabase;
  final String _demoManagerPassword;
  final String _demoMemberPassword;

  static bool isDemoEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return normalized == 'nafaucha@gmail.com' ||
        normalized == 'admin@teamly.com';
  }

  Future<AuthResult> loginWithOfflineDemoFallback({
    required String email,
    required String password,
  }) async {
    try {
      return await login(email: email, password: password);
    } on DioException catch (error) {
      if (!_isBackendUnavailable(error)) rethrow;
      if (isDemoEmail(email)) {
        return loginDemo(email: email, password: password);
      }

      final user =
          await _localDatabase.authenticateLocalAccount(email, password);
      if (user == null) {
        throw const FormatException(
          'Email atau kata sandi akun lokal tidak valid.',
        );
      }
      final token = 'local_account_${user.id}';
      await _storage.save(token);
      await _storage.saveUser(user.toJson());
      return AuthResult(token: token, user: user);
    }
  }

  Future<AuthResult> loginDemo({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!isDemoEmail(normalizedEmail)) {
      throw ArgumentError.value(email, 'email', 'Bukan akun demo Teamly.');
    }
    final user = await _localDatabase.getDemoAccount(normalizedEmail);
    if (user == null) {
      throw StateError('Akun demo tidak tersedia di database lokal.');
    }
    final expectedPassword = normalizedEmail == 'admin@teamly.com'
        ? _demoManagerPassword
        : _demoMemberPassword;
    if (expectedPassword.isEmpty) {
      throw StateError(
        'Credential akun demo offline belum dikonfigurasi pada build ini.',
      );
    }
    if (password != expectedPassword) {
      throw const FormatException(
        'Email atau kata sandi akun demo tidak valid.',
      );
    }

    final token = 'local_demo_${user.id}';
    await _storage.save(token);
    await _storage.saveUser(user.toJson());
    return AuthResult(token: token, user: user);
  }

  Future<AuthResult> login(
      {required String email, required String password}) async {
    final response = await _client.dio.post('/api/auth/login', data: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final data = response.data as Map<String, dynamic>;
    final token = (data['access_token'] ?? '').toString();
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    if (token.isEmpty) throw Exception('Access token tidak ditemukan.');
    await _storage.save(token);
    await _storage.saveUser(user.toJson());
    return AuthResult(token: token, user: user);
  }

  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.dio.post('/api/auth/register', data: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      });
      final data = response.data as Map<String, dynamic>;
      final msg = (data['message'] ?? 'Akun berhasil dibuat.').toString();
      final requiresVerification =
          data['requires_verification'] as bool? ?? false;
      final token = data['access_token']?.toString();
      final userMap = data['user'];

      if (!requiresVerification &&
          token != null &&
          token.isNotEmpty &&
          userMap is Map<String, dynamic>) {
        final user = UserModel.fromJson(userMap);
        await _storage.save(token);
        await _storage.saveUser(user.toJson());
        return RegisterResult(
          message: msg,
          requiresVerification: false,
          auth: AuthResult(token: token, user: user),
        );
      }

      return RegisterResult(message: msg, requiresVerification: true);
    } on DioException catch (error) {
      if (!_isBackendUnavailable(error)) rethrow;
      final user = await _localDatabase.registerLocalAccount(
        name: name,
        email: email,
        password: password,
      );
      final token = 'local_account_${user.id}';
      await _storage.save(token);
      await _storage.saveUser(user.toJson());
      return RegisterResult(
        message:
            'Akun berhasil dibuat dan disimpan di perangkat ini. Login lokal siap digunakan.',
        requiresVerification: false,
        auth: AuthResult(token: token, user: user),
      );
    }
  }

  bool _isBackendUnavailable(DioException error) {
    final statusCode = error.response?.statusCode;
    return error.response == null ||
        statusCode == 404 ||
        (statusCode != null && statusCode >= 500);
  }

  Future<AuthResult> verifyEmail({
    required String email,
    required String code,
  }) async {
    final response = await _client.dio.post('/api/auth/verify-email', data: {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
    });
    final data = response.data as Map<String, dynamic>;
    final token = (data['access_token'] ?? '').toString();
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.save(token);
    await _storage.saveUser(user.toJson());
    return AuthResult(token: token, user: user);
  }

  Future<String> resendVerification({
    required String email,
    required String password,
  }) async {
    final response =
        await _client.dio.post('/api/auth/verification/resend', data: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final data = response.data as Map<String, dynamic>;
    return (data['message'] ?? 'Kode verifikasi baru telah dikirim.')
        .toString();
  }

  Future<UserModel> me() async {
    final response = await _client.dio.get('/api/auth/me');
    final user = UserModel.fromJson(response.data as Map<String, dynamic>);
    await _storage.saveUser(user.toJson());
    return user;
  }

  Future<void> saveLocalSession(String token, UserModel user) async {
    await _storage.save(token);
    await _storage.saveUser(user.toJson());
  }

  Future<String?> readToken() => _storage.read();
  Future<Map<String, dynamic>?> readCachedUser() => _storage.readUser();
  Future<void> logout() => _storage.clear();
}
