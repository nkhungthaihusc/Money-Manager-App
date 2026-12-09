import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:local_auth/local_auth.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:path_provider/path_provider.dart';

abstract class SecurityStorage {
  Object? get(String key);
  Future<void> put(String key, Object? value);
  Future<void> deleteAll(Iterable<String> keys);
}

class MemorySecurityStorage implements SecurityStorage {
  final Map<String, Object?> _data = {};

  @override
  Object? get(String key) => _data[key];

  @override
  Future<void> put(String key, Object? value) async {
    _data[key] = value;
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    for (final key in keys) {
      _data.remove(key);
    }
  }
}

class HiveSecurityStorage implements SecurityStorage {
  HiveSecurityStorage(this._box);

  final Box<dynamic> _box;

  @override
  Object? get(String key) => _box.get(key);

  @override
  Future<void> put(String key, Object? value) => _box.put(key, value);

  @override
  Future<void> deleteAll(Iterable<String> keys) => _box.deleteAll(keys);
}

class AppLockService extends ChangeNotifier {
  AppLockService({
    SecurityStorage? storage,
    LocalAuthentication? localAuth,
    DateTime Function()? now,
  }) : _storage = storage ?? MemorySecurityStorage(),
       _localAuth = localAuth ?? LocalAuthentication(),
       _now = now ?? DateTime.now;

  static const boxName = 'security_lock';
  static const _pinHashKey = 'pin_hash';
  static const _pinSaltKey = 'pin_salt';
  static const _pinLengthKey = 'pin_length';
  static const _biometricKey = 'biometric_enabled';
  static const _failedKey = 'failed_attempts';
  static const _lockoutUntilKey = 'lockout_until_ms';
  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  final SecurityStorage _storage;
  final LocalAuthentication _localAuth;
  final DateTime Function() _now;
  bool _isAuthInProgress = false;

  static Future<AppLockService> open({LocalAuthentication? localAuth}) async {
    if (!kIsWeb) {
      final directory = await getApplicationDocumentsDirectory();
      Hive.init(directory.path);
    }
    final box = await Hive.openBox<dynamic>(boxName);
    return AppLockService(
      storage: HiveSecurityStorage(box),
      localAuth: localAuth,
    );
  }

  bool get isAuthInProgress => _isAuthInProgress;

  bool get isPinEnabled {
    final hash = _storage.get(_pinHashKey);
    final salt = _storage.get(_pinSaltKey);
    return hash is String &&
        hash.isNotEmpty &&
        salt is String &&
        salt.isNotEmpty;
  }

  int get pinLength {
    final raw = _storage.get(_pinLengthKey);
    return raw is int ? raw.clamp(4, 6) : 4;
  }

  bool get isBiometricEnabled =>
      isPinEnabled && ((_storage.get(_biometricKey) as bool?) ?? false);

  int get failedAttempts => (_storage.get(_failedKey) as int?) ?? 0;

  int get remainingLockoutSeconds {
    final untilMs = _storage.get(_lockoutUntilKey) as int?;
    if (untilMs == null) return 0;
    final diffMs = untilMs - _now().millisecondsSinceEpoch;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }

  bool get isLockedOut => remainingLockoutSeconds > 0;

  static String hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static bool isValidPinFormat(String pin) =>
      RegExp(r'^[0-9]{4,6}$').hasMatch(pin);

  Future<void> setPin(String pin) async {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('Mã PIN phải gồm 4 đến 6 chữ số.');
    }
    final salt = _generateSalt();
    final hash = hashPin(pin, salt);
    await _storage.put(_pinSaltKey, salt);
    await _storage.put(_pinHashKey, hash);
    await _storage.put(_pinLengthKey, pin.length);
    await _storage.put(_failedKey, 0);
    await _storage.put(_lockoutUntilKey, null);
    AppLogger.info('Security', 'Đã thiết lập mã PIN (${pin.length} số)');
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    if (!isPinEnabled) return true;
    if (isLockedOut) return false;
    final salt = _storage.get(_pinSaltKey) as String;
    final expectedHash = _storage.get(_pinHashKey) as String;
    final actualHash = hashPin(pin, salt);
    if (_constantTimeEquals(actualHash, expectedHash)) {
      await _storage.put(_failedKey, 0);
      await _storage.put(_lockoutUntilKey, null);
      return true;
    }
    final nextFailed = failedAttempts + 1;
    await _storage.put(_failedKey, nextFailed);
    if (nextFailed >= maxFailedAttempts) {
      final untilMs = _now().add(lockoutDuration).millisecondsSinceEpoch;
      await _storage.put(_lockoutUntilKey, untilMs);
      AppLogger.warn('Security', 'Nhập sai PIN $nextFailed lần, khóa 30s');
    }
    notifyListeners();
    return false;
  }

  Future<void> disablePin() async {
    await _storage.deleteAll([
      _pinHashKey,
      _pinSaltKey,
      _pinLengthKey,
      _biometricKey,
      _failedKey,
      _lockoutUntilKey,
    ]);
    AppLogger.info('Security', 'Đã tắt khóa ứng dụng');
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled && !isPinEnabled) {
      throw StateError('Cần bật mã PIN trước khi bật sinh trắc học.');
    }
    await _storage.put(_biometricKey, enabled);
    AppLogger.info(
      'Security',
      enabled ? 'Đã bật mở khóa sinh trắc học' : 'Đã tắt mở khóa sinh trắc học',
    );
    notifyListeners();
  }

  Future<bool> canUseBiometrics() async {
    if (kIsWeb) return false;
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!canCheck) return false;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (err) {
      AppLogger.warn('Security', 'Kiểm tra sinh trắc học không khả dụng: $err');
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    if (kIsWeb || _isAuthInProgress) return false;
    _isAuthInProgress = true;
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Xác thực để mở khóa Sổ Thu Chi',
        persistAcrossBackgrounding: true,
      );
      if (ok) {
        await _storage.put(_failedKey, 0);
        await _storage.put(_lockoutUntilKey, null);
      }
      return ok;
    } catch (err) {
      AppLogger.warn('Security', 'Xác thực sinh trắc học thất bại: $err');
      return false;
    } finally {
      _isAuthInProgress = false;
    }
  }

  static String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
