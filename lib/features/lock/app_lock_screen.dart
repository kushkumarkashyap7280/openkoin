import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../shared/widgets/openkoin_logo.dart';
import 'app_lock_controller.dart';

/// Full-screen lock gate presented whenever App Lock is enabled and session is locked.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({
    super.key,
    required this.settings,
  });

  final AppSetting settings;

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _autoPromptedBiometric = false;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoPromptBiometric();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _maybeAutoPromptBiometric() async {
    if (_autoPromptedBiometric || !mounted) return;
    if (!widget.settings.appLockBiometricEnabled) return;
    if (!ref.read(appLockStateProvider).autoPromptBiometric) return;
    final available = await ref.read(biometricAvailableProvider.future);
    if (!available || !mounted) return;
    _autoPromptedBiometric = true;
    await ref.read(appLockStateProvider.notifier).unlockWithBiometrics();
  }

  void _syncCooldownTimer(AppLockState lockState) {
    final locked = lockState.attempts.isLockedOut(DateTime.now());
    if (locked && _cooldownTimer == null) {
      _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final current = ref.read(appLockStateProvider);
        if (!current.attempts.isLockedOut(DateTime.now())) {
          timer.cancel();
          _cooldownTimer = null;
          ref.read(appLockStateProvider.notifier).clearError();
        }
        setState(() {});
      });
    } else if (!locked && _cooldownTimer != null) {
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
    }
  }

  void _submitPassword() {
    final ok = ref.read(appLockStateProvider.notifier).unlockWithPassword(
          _passwordController.text,
          widget.settings.appLockPasswordHash,
        );
    if (ok) {
      _passwordController.clear();
    } else {
      _syncCooldownTimer(ref.read(appLockStateProvider));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final lockState = ref.watch(appLockStateProvider);
    final bioAvailable = ref.watch(biometricAvailableProvider).valueOrNull ?? false;
    final showFingerprint =
        widget.settings.appLockBiometricEnabled && bioAvailable;
    final now = DateTime.now();
    final isLockedOut = lockState.attempts.isLockedOut(now);
    final lockoutSecs = lockState.attempts.remainingLockoutSeconds(now);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: t.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: t.isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: t.sheetBackground,
        body: Container(
          decoration: BoxDecoration(gradient: t.backgroundGradient),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const OpenKoinLogo(size: 76, showTile: false),
                      const SizedBox(height: 16),
                      Text(
                        'OpenKoin is locked',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        showFingerprint
                            ? 'Password or fingerprint to unlock.'
                            : 'Enter password to unlock.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: t.textMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: t.pastelMint,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.lock_rounded,
                                    size: 20,
                                    color: t.onHero,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Enter Password',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: t.onHero,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              key: const Key('app_lock_password_input'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              enabled: !isLockedOut,
                              autofocus: !showFingerprint,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) {
                                if (lockState.errorMessage != null && !isLockedOut) {
                                  ref.read(appLockStateProvider.notifier).clearError();
                                }
                              },
                              onSubmitted: (_) => _submitPassword(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: t.onHero,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Password or PIN',
                                hintStyle: TextStyle(
                                  color: t.onHero.withValues(alpha: 0.45),
                                  fontWeight: FontWeight.w600,
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.62),
                                suffixIcon: IconButton(
                                  key: const Key('app_lock_toggle_visibility'),
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                    color: t.onHero,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            if (lockState.errorMessage != null || isLockedOut) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: t.negative.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline_rounded,
                                      size: 16,
                                      color: t.negative,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        isLockedOut
                                            ? 'Too many attempts. Try again in ${lockoutSecs}s.'
                                            : lockState.errorMessage!,
                                        key: const Key('app_lock_error_text'),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: t.negative,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            FilledButton(
                              key: const Key('app_lock_unlock_button'),
                              style: FilledButton.styleFrom(
                                backgroundColor: t.inkStrong,
                                foregroundColor: t.onInk,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: isLockedOut ? null : _submitPassword,
                              child: const Text(
                                'Unlock',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (showFingerprint) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                key: const Key('app_lock_fingerprint_button'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: t.onHero,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.45),
                                  side: BorderSide(
                                    color: t.onHero.withValues(alpha: 0.18),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: lockState.isAuthenticatingBiometric
                                    ? null
                                    : () => ref
                                        .read(appLockStateProvider.notifier)
                                        .unlockWithBiometrics(),
                                icon: const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 22,
                                ),
                                label: Text(
                                  lockState.isAuthenticatingBiometric
                                      ? 'Checking fingerprint...'
                                      : 'Use Fingerprint',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
