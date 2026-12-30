import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BiometricAuthOutcome {
  success,
  unavailable,
  failed,
  canceled,
}

class OwnerSecurityService {
  static const String _kPinHashKey = 'shubh_owner_pin_hash_v1';
  static const String _kPinSaltKey = 'shubh_owner_pin_salt_v1';
  static const String _kBackupPinHashPref = 'shubh_owner_pin_hash_fallback_v1';
  static const String _kBackupPinSaltPref = 'shubh_owner_pin_salt_fallback_v1';

  final LocalAuthentication _localAuth;
  final FlutterSecureStorage _secureStorage;

  OwnerSecurityService({
    LocalAuthentication? localAuth,
    FlutterSecureStorage? secureStorage,
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  Future<bool> hasOwnerPin() async {
    final hash = await _readSecure(_kPinHashKey, _kBackupPinHashPref);
    final salt = await _readSecure(_kPinSaltKey, _kBackupPinSaltPref);
    return hash != null && hash.isNotEmpty && salt != null && salt.isNotEmpty;
  }

  bool isValidPinFormat(String pin) {
    final trimmed = pin.trim();
    return RegExp(r'^\d{4,8}$').hasMatch(trimmed);
  }

  Future<void> setOwnerPin(String rawPin) async {
    final pin = rawPin.trim();
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('PIN must be 4 to 8 digits.');
    }
    final salt = _generateSalt();
    final hash = _hashPin(pin, salt);
    await _writeSecure(_kPinSaltKey, _kBackupPinSaltPref, salt);
    await _writeSecure(_kPinHashKey, _kBackupPinHashPref, hash);
  }

  Future<bool> verifyOwnerPin(String rawPin) async {
    final pin = rawPin.trim();
    if (pin.isEmpty) return false;
    final salt = await _readSecure(_kPinSaltKey, _kBackupPinSaltPref);
    final storedHash = await _readSecure(_kPinHashKey, _kBackupPinHashPref);
    if (salt == null || storedHash == null) return false;
    final candidateHash = _hashPin(pin, salt);
    return _constantTimeEquals(candidateHash, storedHash);
  }

  Future<void> clearOwnerPin() async {
    try {
      await _secureStorage.delete(key: _kPinHashKey);
      await _secureStorage.delete(key: _kPinSaltKey);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kBackupPinHashPref);
    await prefs.remove(_kBackupPinSaltPref);
  }

  Future<bool> canCheckBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      final available = await _localAuth.getAvailableBiometrics();
      return canCheck && available.isNotEmpty;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricAuthOutcome> authenticateBiometric({
    required String reason,
  }) async {
    try {
      final available = await canCheckBiometrics();
      if (!available) return BiometricAuthOutcome.unavailable;

      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
      return ok ? BiometricAuthOutcome.success : BiometricAuthOutcome.failed;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return BiometricAuthOutcome.canceled;
      }
      if (e.code == LocalAuthExceptionCode.noBiometricsEnrolled ||
          e.code == LocalAuthExceptionCode.noBiometricHardware ||
          e.code == LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable) {
        return BiometricAuthOutcome.unavailable;
      }
      return BiometricAuthOutcome.failed;
    } on PlatformException {
      return BiometricAuthOutcome.unavailable;
    } on MissingPluginException {
      return BiometricAuthOutcome.unavailable;
    } catch (_) {
      return BiometricAuthOutcome.failed;
    }
  }

  Future<String?> _readSecure(String secureKey, String fallbackPrefKey) async {
    try {
      final val = await _secureStorage.read(key: secureKey);
      if (val != null && val.isNotEmpty) return val;
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(fallbackPrefKey);
  }

  Future<void> _writeSecure(
    String secureKey,
    String fallbackPrefKey,
    String value,
  ) async {
    bool storedInKeystore = false;
    try {
      await _secureStorage.write(key: secureKey, value: value);
      storedInKeystore = true;
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    if (!storedInKeystore) {
      // Used only in environments without OS Keystore/Keychain (e.g., unit tests).
      await prefs.setString(fallbackPrefKey, value);
    } else {
      await prefs.remove(fallbackPrefKey);
    }
  }

  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt::$pin::shubh_kariy_owner_v1');
    return sha256.convert(bytes).toString();
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
