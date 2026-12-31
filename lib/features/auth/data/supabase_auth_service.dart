import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../domain/auth_account.dart';
import '../domain/auth_service.dart';

class SupabaseAuthService implements AuthService {
  SupabaseAuthService({supabase.SupabaseClient? client})
    : _client = client ?? supabase.Supabase.instance.client;

  final supabase.SupabaseClient _client;

  @override
  Future<AuthAccount?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _accountFor(user.id);
  }

  @override
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
    required AuthRole role,
    String? guardianEmail,
    String? guardianPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (role == AuthRole.guardian) {
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {'name': name.trim(), 'role': 'guardian'},
      );
      final user = response.user;
      if (user == null) {
        throw const AuthException('Check email to confirm your account.');
      }
      if (_client.auth.currentSession == null) {
        throw const AuthException(
          'Account created. Confirm your email, then login.',
        );
      }
      return _accountFor(user.id);
    }
    if (guardianEmail == null ||
        guardianPassword == null ||
        guardianEmail.trim().isEmpty ||
        guardianPassword.isEmpty) {
      throw const AuthException(
        'Guardian email and password are required for a child account.',
      );
    }
    final response = await _client.functions.invoke(
      'create_child_account',
      body: {
        'name': name.trim(),
        'email': normalizedEmail,
        'password': password,
        'guardian_email': guardianEmail.trim().toLowerCase(),
        'guardian_password': guardianPassword,
      },
    );
    final data = response.data as Map<String, dynamic>?;
    final refreshToken = data?['refresh_token'] as String?;
    if (refreshToken == null) {
      throw const AuthException('Child account creation failed.');
    }
    await _client.auth.setSession(refreshToken);
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Child account session could not be restored.');
    }
    return _accountFor(user.id);
  }

  @override
  Future<AuthAccount> login({
    required String email,
    required String password,
    required AuthRole role,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Login failed.');
    }
    final account = await _accountFor(user.id);
    if (account.role != role) {
      await _client.auth.signOut();
      throw const AuthException(
        'Email, password, or account type is incorrect.',
      );
    }
    return account;
  }

  @override
  Future<List<AuthAccount>> linkedChildren(String guardianId) async {
    final links = await _client
        .from('child_guardian_links')
        .select('child_id')
        .eq('guardian_id', guardianId);
    final ids = [
      for (final link in links as List<dynamic>) link['child_id'] as String,
    ];
    if (ids.isEmpty) return [];
    final rows = await _client
        .from('profiles')
        .select('id,email,name,role')
        .inFilter('id', ids);
    return [
      for (final row in rows as List<dynamic>)
        AuthAccount(
          id: row['id'] as String,
          email: row['email'] as String,
          name: row['name'] as String,
          role: AuthRole.values.byName(row['role'] as String),
        ),
    ];
  }

  @override
  Future<void> logout() => _client.auth.signOut();

  Future<AuthAccount> _accountFor(String userId) async {
    final row = await _client
        .from('profiles')
        .select('id,email,name,role')
        .eq('id', userId)
        .single();
    return AuthAccount(
      id: row['id'] as String,
      email: row['email'] as String,
      name: row['name'] as String,
      role: AuthRole.values.byName(row['role'] as String),
    );
  }
}
