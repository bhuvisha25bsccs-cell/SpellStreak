import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/auth_account.dart';
import '../domain/auth_service.dart';

class LocalAuthService implements AuthService {
  LocalAuthService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const _accountsKey = 'spellstreak.accounts.v1';
  static const _sessionKey = 'spellstreak.session.v1';
  static const _iterations = 120000;
  static const _saltLength = 16;
  static const _hashLength = 32;

  final FlutterSecureStorage _storage;

  @override
  Future<AuthAccount?> restoreSession() async {
    final id = await _storage.read(key: _sessionKey);
    if (id == null) return null;
    final account = (await _readAccounts())[id];
    if (account == null) {
      await _storage.delete(key: _sessionKey);
      return null;
    }
    return account;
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
    final id = '${role.name}:$normalizedEmail';
    final accounts = await _readCredentialRecords();
    if (accounts.containsKey(id)) {
      throw const AuthException('An account with this email and role exists.');
    }

    String? guardianId;
    if (role == AuthRole.child) {
      final normalizedGuardianEmail = guardianEmail?.trim().toLowerCase();
      if (normalizedGuardianEmail == null ||
          normalizedGuardianEmail.isEmpty ||
          guardianPassword == null ||
          guardianPassword.isEmpty) {
        throw const AuthException(
          'Guardian email and password are required for a child account.',
        );
      }
      guardianId = 'guardian:$normalizedGuardianEmail';
      final guardian = accounts[guardianId];
      if (guardian == null || !_verifyPassword(guardianPassword, guardian)) {
        throw const AuthException(
          'Guardian credentials are incorrect. A guardian account must exist.',
        );
      }
    }

    final salt = _randomBytes(_saltLength);
    final passwordHash = _hashPassword(password, salt);
    final account = AuthAccount(
      id: id,
      email: normalizedEmail,
      name: name.trim(),
      role: role,
      guardianId: guardianId,
    );
    accounts[id] = _CredentialRecord(
      account: account,
      salt: base64Url.encode(salt),
      passwordHash: base64Url.encode(passwordHash),
    );
    await _writeCredentialRecords(accounts);
    await _storage.write(key: _sessionKey, value: id);
    return account;
  }

  @override
  Future<AuthAccount> login({
    required String email,
    required String password,
    required AuthRole role,
  }) async {
    final id = '${role.name}:${email.trim().toLowerCase()}';
    final record = (await _readCredentialRecords())[id];
    if (record == null || !_verifyPassword(password, record)) {
      throw const AuthException(
        'Email, password, or account type is incorrect.',
      );
    }
    await _storage.write(key: _sessionKey, value: id);
    return record.account;
  }

  @override
  Future<void> logout() => _storage.delete(key: _sessionKey);

  @override
  Future<List<AuthAccount>> linkedChildren(String guardianId) async {
    final accounts = await _readAccounts();
    return [
      for (final account in accounts.values)
        if (account.isChild && account.guardianId == guardianId) account,
    ];
  }

  Future<Map<String, AuthAccount>> _readAccounts() async {
    final records = await _readCredentialRecords();
    return {
      for (final entry in records.entries) entry.key: entry.value.account,
    };
  }

  Future<Map<String, _CredentialRecord>> _readCredentialRecords() async {
    final raw = await _storage.read(key: _accountsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final entry in decoded.entries)
        entry.key: _CredentialRecord.fromJson(
          entry.value as Map<String, dynamic>,
        ),
    };
  }

  Future<void> _writeCredentialRecords(
    Map<String, _CredentialRecord> records,
  ) async {
    final encoded = jsonEncode({
      for (final entry in records.entries) entry.key: entry.value.toJson(),
    });
    await _storage.write(key: _accountsKey, value: encoded);
  }

  bool _verifyPassword(String password, _CredentialRecord record) {
    final salt = base64Url.decode(record.salt);
    final expected = base64Url.decode(record.passwordHash);
    final actual = _hashPassword(password, salt);
    return _constantTimeEquals(actual, expected);
  }

  Uint8List _hashPassword(String password, Uint8List salt) {
    final passwordBytes = utf8.encode(password);
    final result = Uint8List(_hashLength);
    var resultOffset = 0;
    var blockIndex = 1;
    while (resultOffset < _hashLength) {
      final block = Uint8List.fromList([...salt, ..._int32Be(blockIndex)]);
      var u = Uint8List.fromList(
        Hmac(sha256, passwordBytes).convert(block).bytes,
      );
      final t = Uint8List.fromList(u);
      for (var iteration = 1; iteration < _iterations; iteration++) {
        u = Uint8List.fromList(Hmac(sha256, passwordBytes).convert(u).bytes);
        for (var i = 0; i < t.length; i++) {
          t[i] ^= u[i];
        }
      }
      final take = min(_hashLength - resultOffset, t.length);
      result.setRange(resultOffset, resultOffset + take, t);
      resultOffset += take;
      blockIndex++;
    }
    return result;
  }

  Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  Uint8List _int32Be(int value) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.big);

  bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}

class _CredentialRecord {
  const _CredentialRecord({
    required this.account,
    required this.salt,
    required this.passwordHash,
  });

  final AuthAccount account;
  final String salt;
  final String passwordHash;

  Map<String, Object?> toJson() => {
    'account': account.toJson(),
    'salt': salt,
    'passwordHash': passwordHash,
  };

  factory _CredentialRecord.fromJson(Map<String, dynamic> json) =>
      _CredentialRecord(
        account: AuthAccount.fromJson(json['account'] as Map<String, dynamic>),
        salt: json['salt'] as String,
        passwordHash: json['passwordHash'] as String,
      );
}
