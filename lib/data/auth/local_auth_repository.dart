import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_repository.dart';

/// Tiny key-value store abstraction so tests can use memory.
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureStore implements SecureStore {
  const FlutterSecureStore([this._s = const FlutterSecureStorage()]);
  final FlutterSecureStorage _s;
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class MemoryStore implements SecureStore {
  final map = <String, String>{};
  @override
  Future<String?> read(String key) async => map[key];
  @override
  Future<void> write(String key, String value) async => map[key] = value;
  @override
  Future<void> delete(String key) async => map.remove(key);
}

/// PBKDF2-HMAC-SHA256.
Uint8List pbkdf2(List<int> password, List<int> salt, int iterations, int length) {
  final hmac = Hmac(sha256, password);
  final out = BytesBuilder();
  var block = 1;
  while (out.length < length) {
    final blockBytes = Uint8List(4)..buffer.asByteData().setUint32(0, block);
    var u = hmac.convert([...salt, ...blockBytes]).bytes;
    final t = List<int>.from(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    out.add(t);
    block++;
  }
  return Uint8List.fromList(out.toBytes().sublist(0, length));
}

/// Offline account stored on this device only. Passwords are salted and
/// hashed with PBKDF2; nothing leaves the phone.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository({SecureStore? store, this.iterations = 20000, Random? random})
      : _store = store ?? const FlutterSecureStore(),
        _rand = random ?? Random.secure();

  final SecureStore _store;
  final Random _rand;
  final int iterations;

  static const _usersKey = 'kk.users';
  static const _sessionKey = 'kk.session';

  @override
  String get backendName => 'On this device';

  @override
  PasswordResetMode get resetMode => PasswordResetMode.recoveryCode;

  Future<Map<String, dynamic>> _users() async {
    final raw = await _store.read(_usersKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map).cast<String, dynamic>();
  }

  Future<void> _saveUsers(Map<String, dynamic> u) => _store.write(_usersKey, jsonEncode(u));

  String _salt() => base64Encode(List<int>.generate(16, (_) => _rand.nextInt(256)));

  String _hash(String secret, String salt) => base64Encode(pbkdf2(utf8.encode(secret), base64Decode(salt), iterations, 32));

  String _recoveryCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String part() => List.generate(4, (_) => alphabet[_rand.nextInt(alphabet.length)]).join();
    return '${part()}-${part()}-${part()}';
  }

  static String _norm(String email) => email.trim().toLowerCase();

  bool _check(String secret, String salt, String hash) {
    final a = _hash(secret, salt);
    // constant-time compare
    if (a.length != hash.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ hash.codeUnitAt(i);
    }
    return diff == 0;
  }

  AppUser _user(String email, Map u) => AppUser(id: u['id'] as String, email: email, name: u['name'] as String);

  @override
  Future<AppUser?> currentUser() async {
    final email = await _store.read(_sessionKey);
    if (email == null) return null;
    final u = (await _users())[email];
    return u == null ? null : _user(email, u as Map);
  }

  @override
  Future<SignUpResult> signUp({required String name, required String email, required String password}) async {
    final e = _norm(email);
    final err = validateEmail(e) ?? validatePassword(password);
    if (err != null) throw AuthException(err);
    if (name.trim().isEmpty) throw const AuthException('Tell us your name');
    final users = await _users();
    if (users.containsKey(e)) throw const AuthException('An account with this email already exists on this device');
    final salt = _salt();
    final code = _recoveryCode();
    final codeSalt = _salt();
    users[e] = {
      'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
      'name': name.trim(),
      'salt': salt,
      'hash': _hash(password, salt),
      'codeSalt': codeSalt,
      'codeHash': _hash(code, codeSalt),
    };
    await _saveUsers(users);
    await _store.write(_sessionKey, e);
    return SignUpResult(_user(e, users[e] as Map), recoveryCode: code);
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final e = _norm(email);
    final u = (await _users())[e] as Map?;
    if (u == null || !_check(password, u['salt'] as String, u['hash'] as String)) {
      throw const AuthException('Email or password is incorrect');
    }
    await _store.write(_sessionKey, e);
    return _user(e, u);
  }

  @override
  Future<void> signOut() => _store.delete(_sessionKey);

  @override
  Future<void> resetPassword({required String email, String? recoveryCode, String? newPassword}) async {
    final e = _norm(email);
    final users = await _users();
    final u = users[e] as Map?;
    final code = (recoveryCode ?? '').trim().toUpperCase();
    if (u == null || !_check(code, u['codeSalt'] as String, u['codeHash'] as String)) {
      throw const AuthException('That recovery code does not match this email');
    }
    final err = validatePassword(newPassword ?? '');
    if (err != null) throw AuthException(err);
    final salt = _salt();
    u['salt'] = salt;
    u['hash'] = _hash(newPassword!, salt);
    users[e] = u;
    await _saveUsers(users);
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final e = await _store.read(_sessionKey);
    if (e == null) throw const AuthException('Not signed in');
    final users = await _users();
    final u = users[e] as Map?;
    if (u == null || !_check(password, u['salt'] as String, u['hash'] as String)) {
      throw const AuthException('Password is incorrect');
    }
    users.remove(e);
    await _saveUsers(users);
    await _store.delete(_sessionKey);
  }
}
