import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/domain/app_lock_service.dart';
import 'package:openkoin/features/lock/app_lock_controller.dart';

class _FakeBiometricService implements BiometricAuthService {
  _FakeBiometricService({this.authResult = true});

  bool available = true;
  bool authResult;
  bool shouldThrow = false;
  int authenticateCalls = 0;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authenticateCalls++;
    if (shouldThrow) throw Exception('sensor error');
    return authResult;
  }
}

void main() {
  group('Password validation', () {
    test('rejects empty, whitespace, too short, and too long passwords', () {
      expect(validateAppLockPassword(''), isNotNull);
      expect(validateAppLockPassword('   '), isNotNull);
      expect(validateAppLockPassword('123'), isNotNull);
      expect(validateAppLockPassword('a' * 65), isNotNull);
    });

    test('accepts 4-digit PIN and regular password with symbols', () {
      expect(validateAppLockPassword('1234'), isNull);
      expect(validateAppLockPassword('MyKoin!2026'), isNull);
      expect(validateAppLockPassword('a' * 64), isNull);
    });

    test('confirmation validation checks empty and mismatch', () {
      expect(validateAppLockPasswordMatch('secret', ''), isNotNull);
      expect(validateAppLockPasswordMatch('secret', 'other'), isNotNull);
      expect(validateAppLockPasswordMatch('secret', 'secret'), isNull);
    });
  });

  group('PBKDF2-HMAC-SHA256 hashing & verification', () {
    test('verifies matching password and rejects wrong password', () {
      final hash = hashAppLockPassword('OpenKoin#42', iterations: 500);
      expect(hash.startsWith('pbkdf2_sha256\$500\$'), isTrue);
      expect(verifyAppLockPassword('OpenKoin#42', hash), isTrue);
      expect(verifyAppLockPassword('openkoin#42', hash), isFalse);
      expect(verifyAppLockPassword('wrong', hash), isFalse);
      expect(verifyAppLockPassword('', hash), isFalse);
    });

    test('generates unique salted hashes for identical passwords', () {
      final h1 = hashAppLockPassword('1234', iterations: 200);
      final h2 = hashAppLockPassword('1234', iterations: 200);
      expect(h1, isNot(equals(h2)));
      expect(verifyAppLockPassword('1234', h1), isTrue);
      expect(verifyAppLockPassword('1234', h2), isTrue);
    });

    test('is deterministic when given a fixed salt', () {
      final salt = Uint8List.fromList(List<int>.generate(16, (i) => i + 1));
      final h1 = hashAppLockPassword('pin99', salt: salt, iterations: 200);
      final h2 = hashAppLockPassword('pin99', salt: salt, iterations: 200);
      expect(h1, equals(h2));
    });

    test('rejects null, empty, and malformed hashes safely', () {
      expect(verifyAppLockPassword('1234', null), isFalse);
      expect(verifyAppLockPassword('1234', ''), isFalse);
      expect(verifyAppLockPassword('1234', 'not-a-valid-hash'), isFalse);
      expect(verifyAppLockPassword('1234', 'pbkdf2_sha256\$0\$aa\$bb'), isFalse);
      expect(verifyAppLockPassword('1234', 'pbkdf2_sha256\$10\$zz\$bb'), isFalse);
      expect(verifyAppLockPassword('1234', 'md5\$10\$aabb\$ccdd'), isFalse);
    });
  });

  group('AppLockAttemptState cooldown', () {
    test('locks out after 5 failures for 30s and escalates to 60s at 10', () {
      final base = DateTime(2026, 12, 29, 10, 0, 0);
      var state = const AppLockAttemptState();

      for (var i = 0; i < 4; i++) {
        state = state.recordFailure(base);
        expect(state.isLockedOut(base), isFalse);
      }

      // 5th failure triggers 30s cooldown
      state = state.recordFailure(base);
      expect(state.failedAttempts, 5);
      expect(state.isLockedOut(base), isTrue);
      expect(state.remainingLockoutSeconds(base), 30);
      expect(state.isLockedOut(base.add(const Duration(seconds: 31))), isFalse);

      // 10th failure triggers 60s cooldown
      for (var i = 5; i < 10; i++) {
        state = state.recordFailure(base);
      }
      expect(state.failedAttempts, 10);
      expect(state.remainingLockoutSeconds(base), 60);

      // Success clears attempts & lockout
      final reset = state.recordSuccess();
      expect(reset.failedAttempts, 0);
      expect(reset.isLockedOut(base), isFalse);
    });
  });

  group('shouldRelockOnResume', () {
    final t0 = DateTime(2026, 12, 29, 10, 0, 0);

    test('returns false when disabled, missing password, or never paused', () {
      expect(
        shouldRelockOnResume(
          appLockEnabled: false,
          hasPassword: true,
          backgroundedAt: t0,
          resumedAt: t0.add(const Duration(minutes: 5)),
          timeoutSeconds: 0,
        ),
        isFalse,
      );
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: false,
          backgroundedAt: t0,
          resumedAt: t0.add(const Duration(minutes: 5)),
          timeoutSeconds: 0,
        ),
        isFalse,
      );
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: true,
          backgroundedAt: null,
          resumedAt: t0,
          timeoutSeconds: 0,
        ),
        isFalse,
      );
    });

    test('respects immediate, delayed timeout, and clock skew', () {
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: true,
          backgroundedAt: t0,
          resumedAt: t0.add(const Duration(seconds: 1)),
          timeoutSeconds: 0,
        ),
        isTrue,
      );
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: true,
          backgroundedAt: t0,
          resumedAt: t0.add(const Duration(seconds: 29)),
          timeoutSeconds: 30,
        ),
        isFalse,
      );
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: true,
          backgroundedAt: t0,
          resumedAt: t0.add(const Duration(seconds: 30)),
          timeoutSeconds: 30,
        ),
        isTrue,
      );
      expect(
        shouldRelockOnResume(
          appLockEnabled: true,
          hasPassword: true,
          backgroundedAt: t0,
          resumedAt: t0.subtract(const Duration(seconds: 5)),
          timeoutSeconds: 300,
        ),
        isTrue,
      );
    });
  });

  group('AppLockNotifier', () {
    test('handles password unlock, failed attempts, and lockout', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appLockStateProvider.notifier);
      final hash = hashAppLockPassword('pass123', iterations: 200);
      final t0 = DateTime(2026, 12, 29, 12, 0, 0);

      expect(notifier.unlockWithPassword('', hash, now: t0), isFalse);
      expect(container.read(appLockStateProvider).errorMessage, isNotNull);

      for (var i = 0; i < 5; i++) {
        expect(notifier.unlockWithPassword('wrong', hash, now: t0), isFalse);
      }
      expect(
        container.read(appLockStateProvider).attempts.isLockedOut(t0),
        isTrue,
      );
      // Even right password is blocked during cooldown
      expect(notifier.unlockWithPassword('pass123', hash, now: t0), isFalse);

      // Works once cooldown expires
      final after = t0.add(const Duration(seconds: 31));
      expect(notifier.unlockWithPassword('pass123', hash, now: after), isTrue);
      expect(container.read(appLockStateProvider).isUnlocked, isTrue);
      expect(container.read(appLockStateProvider).attempts.failedAttempts, 0);
    });

    test('handles biometric unlock success, failure, and error', () async {
      final fakeBio = _FakeBiometricService(authResult: false);
      final container = ProviderContainer(
        overrides: [biometricAuthServiceProvider.overrideWithValue(fakeBio)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appLockStateProvider.notifier);
      expect(await notifier.unlockWithBiometrics(), isFalse);
      expect(container.read(appLockStateProvider).isUnlocked, isFalse);

      fakeBio.shouldThrow = true;
      expect(await notifier.unlockWithBiometrics(), isFalse);
      expect(container.read(appLockStateProvider).errorMessage, isNotNull);

      fakeBio
        ..shouldThrow = false
        ..authResult = true;
      expect(await notifier.unlockWithBiometrics(), isTrue);
      expect(container.read(appLockStateProvider).isUnlocked, isTrue);
      expect(container.read(appLockStateProvider).errorMessage, isNull);
    });
  });

  group('AppDatabase app lock persistence', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('defaults have app lock off and persists set/update/disable', () async {
      var settings = await db.getSettings();
      expect(settings.appLockEnabled, isFalse);
      expect(settings.appLockPasswordHash, isNull);
      expect(settings.appLockBiometricEnabled, isFalse);
      expect(settings.appLockTimeoutSeconds, 0);

      final hash = hashAppLockPassword('Secret99', iterations: 200);
      await db.setAppLockPassword(passwordHash: hash, enableLock: true);
      await db.setAppLockBiometricEnabled(true);
      await db.setAppLockTimeoutSeconds(60);

      settings = await db.getSettings();
      expect(settings.appLockEnabled, isTrue);
      expect(verifyAppLockPassword('Secret99', settings.appLockPasswordHash), isTrue);
      expect(settings.appLockBiometricEnabled, isTrue);
      expect(settings.appLockTimeoutSeconds, 60);

      await db.disableAppLock();
      settings = await db.getSettings();
      expect(settings.appLockEnabled, isFalse);
      expect(settings.appLockPasswordHash, isNull);
      expect(settings.appLockBiometricEnabled, isFalse);
    });

    test('lifecycle auto-relock respects timeout in settings', () async {
      final hash = hashAppLockPassword('1234', iterations: 200);
      await db.setAppLockPassword(passwordHash: hash, enableLock: true);
      await db.setAppLockTimeoutSeconds(30);
      final settings = await db.getSettings();

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appLockStateProvider.notifier);
      notifier.markUnlocked();

      final t0 = DateTime(2026, 12, 29, 9, 0, 0);
      notifier.onAppPaused(now: t0);
      notifier.onAppResumed(
        settings: settings,
        now: t0.add(const Duration(seconds: 15)),
      );
      expect(container.read(appLockStateProvider).isUnlocked, isTrue);

      notifier.onAppPaused(now: t0);
      notifier.onAppResumed(
        settings: settings,
        now: t0.add(const Duration(seconds: 30)),
      );
      expect(container.read(appLockStateProvider).isUnlocked, isFalse);
    });
  });
}
