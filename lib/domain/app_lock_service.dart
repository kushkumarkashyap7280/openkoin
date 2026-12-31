import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Default PBKDF2-HMAC-SHA256 iteration count for local password hashing.
const int kDefaultPasswordHashIterations = 12000;

/// Supported auto-lock delay options when returning from background.
const List<({int seconds, String label})> kAppLockTimeoutOptions = [
  (seconds: 0, label: 'Immediate'),
  (seconds: 30, label: '30s'),
  (seconds: 60, label: '1m'),
  (seconds: 300, label: '5m'),
];

/// Validates a new app lock password (supports numeric PINs or full passwords).
/// Returns an error message if invalid, or `null` if valid.
String? validateAppLockPassword(String password) {
  final trimmed = password.trim();
  if (trimmed.isEmpty) {
    return 'Please enter a password.';
  }
  if (trimmed.length < 4) {
    return 'Password must be at least 4 characters.';
  }
  if (password.length > 64) {
    return 'Password must be 64 characters or fewer.';
  }
  return null;
}

/// Validates that the confirmation input matches [password].
String? validateAppLockPasswordMatch(String password, String confirm) {
  if (confirm.isEmpty) {
    return 'Please confirm your password.';
  }
  if (password != confirm) {
    return 'Passwords do not match.';
  }
  return null;
}

/// Generates a cryptographically secure random salt of [length] bytes.
Uint8List generatePasswordSalt([int length = 16]) {
  final rng = Random.secure();
  return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
}

/// Derives a 32-byte key from [password] and [salt] using PBKDF2-HMAC-SHA256.
Uint8List _pbkdf2HmacSha256({
  required List<int> passwordBytes,
  required List<int> salt,
  required int iterations,
  int keyLength = 32,
}) {
  final hmac = Hmac(sha256, passwordBytes);
  final blockCount = (keyLength + 31) ~/ 32;
  final output = BytesBuilder(copy: false);

  for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
    final blockInput = Uint8List(salt.length + 4);
    blockInput.setRange(0, salt.length, salt);
    blockInput[salt.length] = (blockIndex >> 24) & 0xff;
    blockInput[salt.length + 1] = (blockIndex >> 16) & 0xff;
    blockInput[salt.length + 2] = (blockIndex >> 8) & 0xff;
    blockInput[salt.length + 3] = blockIndex & 0xff;

    var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
    final t = Uint8List.fromList(u);

    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    output.add(t);
  }

  return Uint8List.sublistView(output.toBytes(), 0, keyLength);
}

String _bytesToHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final b in bytes) {
    buffer.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

Uint8List? _hexToBytes(String hex) {
  if (hex.isEmpty || hex.length.isOdd) return null;
  final bytes = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < hex.length; i += 2) {
    final value = int.tryParse(hex.substring(i, i + 2), radix: 16);
    if (value == null) return null;
    bytes[i ~/ 2] = value;
  }
  return bytes;
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Hashes [password] with a random salt using PBKDF2-HMAC-SHA256.
/// Format: `pbkdf2_sha256$<iterations>$<saltHex>$<derivedHex>`.
String hashAppLockPassword(
  String password, {
  Uint8List? salt,
  int iterations = kDefaultPasswordHashIterations,
}) {
  final effectiveSalt = salt ?? generatePasswordSalt();
  final derived = _pbkdf2HmacSha256(
    passwordBytes: utf8.encode(password),
    salt: effectiveSalt,
    iterations: iterations,
  );
  return 'pbkdf2_sha256\$$iterations\$${_bytesToHex(effectiveSalt)}\$${_bytesToHex(derived)}';
}

/// Verifies [password] against a [storedHash] created by [hashAppLockPassword].
bool verifyAppLockPassword(String password, String? storedHash) {
  if (storedHash == null || storedHash.isEmpty) return false;
  final parts = storedHash.split('\$');
  if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') return false;

  final iterations = int.tryParse(parts[1]);
  final salt = _hexToBytes(parts[2]);
  final expected = _hexToBytes(parts[3]);
  if (iterations == null || iterations <= 0 || salt == null || expected == null) {
    return false;
  }

  final derived = _pbkdf2HmacSha256(
    passwordBytes: utf8.encode(password),
    salt: salt,
    iterations: iterations,
    keyLength: expected.length,
  );
  return _constantTimeEquals(derived, expected);
}

/// Immutable failed-attempt tracker providing offline brute-force cooldowns.
class AppLockAttemptState {
  const AppLockAttemptState({
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final int failedAttempts;
  final DateTime? lockedUntil;

  static const int maxFreeAttempts = 5;

  bool isLockedOut(DateTime now) {
    final until = lockedUntil;
    return until != null && now.isBefore(until);
  }

  int remainingLockoutSeconds(DateTime now) {
    final until = lockedUntil;
    if (until == null || !now.isBefore(until)) return 0;
    final diffMs = until.difference(now).inMilliseconds;
    return (diffMs / 1000).ceil();
  }

  AppLockAttemptState recordFailure(DateTime now) {
    final nextAttempts = failedAttempts + 1;
    if (nextAttempts >= maxFreeAttempts) {
      final tier = nextAttempts >= 10 ? 60 : 30;
      return AppLockAttemptState(
        failedAttempts: nextAttempts,
        lockedUntil: now.add(Duration(seconds: tier)),
      );
    }
    return AppLockAttemptState(failedAttempts: nextAttempts);
  }

  AppLockAttemptState recordSuccess() => const AppLockAttemptState();
}

/// Returns `true` when the app should re-lock upon returning from background.
bool shouldRelockOnResume({
  required bool appLockEnabled,
  required bool hasPassword,
  required DateTime? backgroundedAt,
  required DateTime resumedAt,
  required int timeoutSeconds,
}) {
  if (!appLockEnabled || !hasPassword || backgroundedAt == null) {
    return false;
  }
  final elapsed = resumedAt.difference(backgroundedAt);
  if (elapsed.isNegative) return true;
  if (timeoutSeconds <= 0) return true;
  return elapsed.inSeconds >= timeoutSeconds;
}

/// Abstract biometric authentication wrapper so app lock logic is testable.
abstract class BiometricAuthService {
  Future<bool> isBiometricAvailable();
  Future<bool> authenticate({required String reason});
}

/// Production biometric authentication service backed by `local_auth`.
class LocalAuthBiometricService implements BiometricAuthService {
  LocalAuthBiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck || !isSupported) return false;
      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
