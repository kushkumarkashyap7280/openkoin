import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../domain/app_lock_service.dart';

/// Injectable biometric authentication service provider (override in tests).
final biometricAuthServiceProvider = Provider<BiometricAuthService>((ref) {
  return LocalAuthBiometricService();
});

/// Whether biometric / fingerprint unlock is available and enrolled on this device.
final biometricAvailableProvider = FutureProvider<bool>((ref) {
  return ref.watch(biometricAuthServiceProvider).isBiometricAvailable();
});

/// Runtime lock session state (not persisted — resets to locked on cold start).
class AppLockState {
  const AppLockState({
    this.isUnlocked = false,
    this.backgroundedAt,
    this.attempts = const AppLockAttemptState(),
    this.isAuthenticatingBiometric = false,
    this.autoPromptBiometric = true,
    this.errorMessage,
  });

  final bool isUnlocked;
  final DateTime? backgroundedAt;
  final AppLockAttemptState attempts;
  final bool isAuthenticatingBiometric;
  final bool autoPromptBiometric;
  final String? errorMessage;

  AppLockState copyWith({
    bool? isUnlocked,
    DateTime? backgroundedAt,
    bool clearBackgroundedAt = false,
    AppLockAttemptState? attempts,
    bool? isAuthenticatingBiometric,
    bool? autoPromptBiometric,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppLockState(
      isUnlocked: isUnlocked ?? this.isUnlocked,
      backgroundedAt:
          clearBackgroundedAt ? null : (backgroundedAt ?? this.backgroundedAt),
      attempts: attempts ?? this.attempts,
      isAuthenticatingBiometric:
          isAuthenticatingBiometric ?? this.isAuthenticatingBiometric,
      autoPromptBiometric: autoPromptBiometric ?? this.autoPromptBiometric,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppLockNotifier extends Notifier<AppLockState> {
  @override
  AppLockState build() => const AppLockState();

  /// Verifies [password] against [storedHash] with brute-force cooldown.
  bool unlockWithPassword(
    String password,
    String? storedHash, {
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    if (state.attempts.isLockedOut(currentTime)) {
      final secs = state.attempts.remainingLockoutSeconds(currentTime);
      state = state.copyWith(
        errorMessage: 'Too many attempts. Try again in ${secs}s.',
      );
      return false;
    }

    if (password.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your password.');
      return false;
    }

    if (verifyAppLockPassword(password, storedHash)) {
      state = state.copyWith(
        isUnlocked: true,
        clearBackgroundedAt: true,
        attempts: state.attempts.recordSuccess(),
        clearError: true,
      );
      return true;
    }

    final nextAttempts = state.attempts.recordFailure(currentTime);
    final String msg;
    if (nextAttempts.isLockedOut(currentTime)) {
      final secs = nextAttempts.remainingLockoutSeconds(currentTime);
      msg = 'Too many wrong attempts. Try again in ${secs}s.';
    } else {
      final remaining =
          AppLockAttemptState.maxFreeAttempts - nextAttempts.failedAttempts;
      msg = remaining == 1
          ? 'Incorrect password. 1 attempt left before cooldown.'
          : 'Incorrect password. Please try again.';
    }
    state = state.copyWith(attempts: nextAttempts, errorMessage: msg);
    return false;
  }

  /// Triggers biometric / fingerprint unlock via [biometricAuthServiceProvider].
  Future<bool> unlockWithBiometrics({
    String reason = 'Unlock OpenKoin with your fingerprint',
  }) async {
    if (state.isAuthenticatingBiometric) return false;
    state = state.copyWith(isAuthenticatingBiometric: true, clearError: true);
    try {
      final bio = ref.read(biometricAuthServiceProvider);
      final ok = await bio.authenticate(reason: reason);
      if (ok) {
        state = state.copyWith(
          isUnlocked: true,
          clearBackgroundedAt: true,
          attempts: state.attempts.recordSuccess(),
          isAuthenticatingBiometric: false,
          clearError: true,
        );
        return true;
      }
      state = state.copyWith(isAuthenticatingBiometric: false);
      return false;
    } catch (_) {
      state = state.copyWith(
        isAuthenticatingBiometric: false,
        errorMessage: 'Fingerprint unlock failed. Please use your password.',
      );
      return false;
    }
  }

  /// Runs a biometric prompt (e.g., from Settings) without triggering lifecycle re-lock.
  Future<bool> confirmBiometric({required String reason}) async {
    if (state.isAuthenticatingBiometric) return false;
    state = state.copyWith(isAuthenticatingBiometric: true);
    try {
      return await ref
          .read(biometricAuthServiceProvider)
          .authenticate(reason: reason);
    } catch (_) {
      return false;
    } finally {
      state = state.copyWith(isAuthenticatingBiometric: false);
    }
  }

  /// Records when the app goes into the background (ignoring active biometric dialogs).
  void onAppPaused({DateTime? now}) {
    if (state.isAuthenticatingBiometric) return;
    if (!state.isUnlocked) return;
    state = state.copyWith(backgroundedAt: now ?? DateTime.now());
  }

  /// Re-locks the app on resume if the configured timeout has elapsed.
  void onAppResumed({
    required AppSetting settings,
    DateTime? now,
  }) {
    if (state.isAuthenticatingBiometric) return;
    final hasPassword =
        settings.appLockPasswordHash != null &&
        settings.appLockPasswordHash!.isNotEmpty;
    final shouldLock = shouldRelockOnResume(
      appLockEnabled: settings.appLockEnabled,
      hasPassword: hasPassword,
      backgroundedAt: state.backgroundedAt,
      resumedAt: now ?? DateTime.now(),
      timeoutSeconds: settings.appLockTimeoutSeconds,
    );
    if (shouldLock) {
      state = state.copyWith(
        isUnlocked: false,
        autoPromptBiometric: true,
        clearBackgroundedAt: true,
        clearError: true,
      );
    } else {
      state = state.copyWith(clearBackgroundedAt: true);
    }
  }

  void lockNow() {
    state = state.copyWith(
      isUnlocked: false,
      autoPromptBiometric: false,
      clearBackgroundedAt: true,
      clearError: true,
    );
  }

  void markUnlocked() {
    state = state.copyWith(
      isUnlocked: true,
      autoPromptBiometric: true,
      clearBackgroundedAt: true,
      attempts: state.attempts.recordSuccess(),
      clearError: true,
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final appLockStateProvider =
    NotifierProvider<AppLockNotifier, AppLockState>(AppLockNotifier.new);
