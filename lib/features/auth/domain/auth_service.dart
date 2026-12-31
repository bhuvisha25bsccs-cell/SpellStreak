import 'auth_account.dart';

abstract interface class AuthService {
  Future<AuthAccount?> restoreSession();
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
    required AuthRole role,
    String? guardianEmail,
    String? guardianPassword,
  });
  Future<AuthAccount> login({
    required String email,
    required String password,
    required AuthRole role,
  });
  Future<List<AuthAccount>> linkedChildren(String guardianId);
  Future<void> logout();
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
