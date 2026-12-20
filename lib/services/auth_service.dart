import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Secure storage owns PIN setup and biometric preferences; the PIN is never stored as plain text.
class AuthService {
  AuthService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _pinHashKey = 'perapal_pin_hash';
  static const _pinSaltKey = 'perapal_pin_salt';
  static const _biometricKey = 'perapal_biometric_enabled';

  Future<bool> hasPin() async {
    try {
      final hash = await _storage.read(key: _pinHashKey);
      return hash != null && hash.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> biometricEnabled() async {
    try {
      return await _storage.read(key: _biometricKey) == 'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> savePin(String pin, {required bool biometricEnabled}) async {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    final salt = base64Url.encode(saltBytes);
    final hash = _hashPin(pin, salt);

    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(
      key: _biometricKey,
      value: biometricEnabled ? 'true' : 'false',
    );
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _pinSaltKey);
    final savedHash = await _storage.read(key: _pinHashKey);
    if (salt == null || savedHash == null) return false;
    return _hashPin(pin, salt) == savedHash;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricKey, value: enabled ? 'true' : 'false');
  }

  Future<void> clearCredentials() async {
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _biometricKey);
  }

  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }
}
