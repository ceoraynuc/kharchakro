import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../data/auth/local_auth_repository.dart';

/// Optional PIN / biometric lock in front of the app.
class AppLockService {
  AppLockService({SecureStore? store}) : _store = store ?? const FlutterSecureStore();
  final SecureStore _store;
  final _localAuth = LocalAuthentication();

  static const _key = 'kk.pin';

  Future<void> setPin(String pin) async {
    final rand = Random.secure();
    final salt = base64Encode(List<int>.generate(16, (_) => rand.nextInt(256)));
    final hash = base64Encode(pbkdf2(utf8.encode(pin), base64Decode(salt), 10000, 32));
    await _store.write(_key, '$salt:$hash');
  }

  Future<bool> hasPin() async => (await _store.read(_key)) != null;

  Future<bool> checkPin(String pin) async {
    final v = await _store.read(_key);
    if (v == null) return false;
    final i = v.indexOf(':');
    final salt = v.substring(0, i);
    final hash = v.substring(i + 1);
    return base64Encode(pbkdf2(utf8.encode(pin), base64Decode(salt), 10000, 32)) == hash;
  }

  Future<void> clearPin() => _store.delete(_key);

  Future<bool> biometricsAvailable() async {
    if (kIsWeb) return false;
    try {
      return await _localAuth.canCheckBiometrics && await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    if (kIsWeb) return false;
    try {
      return await _localAuth.authenticate(localizedReason: 'Unlock Kharcha Kro', biometricOnly: true);
    } catch (_) {
      return false;
    }
  }
}

final appLockProvider = Provider<AppLockService>((ref) => AppLockService());
