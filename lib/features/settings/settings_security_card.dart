import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/app_lock_service.dart';
import '../lock/app_lock_controller.dart';
import '../lock/app_lock_dialogs.dart';
import '../../shared/widgets/koin_toast.dart';

/// Pastel Mint card managing App Lock password, fingerprint unlock, timeout, and manual lock.
class SettingsSecurityCard extends ConsumerWidget {
  const SettingsSecurityCard({
    super.key,
    required this.settings,
  });

  final AppSetting? settings;

  Future<void> _toggleAppLock(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final current = settings;
    if (current == null) return;
    final db = ref.read(appDatabaseProvider);

    if (enable) {
      final password = await showSetAppLockPasswordDialog(context);
      if (password == null || !context.mounted) return;
      final hash = hashAppLockPassword(password);
      await db.setAppLockPassword(passwordHash: hash, enableLock: true);
      ref.read(appLockStateProvider.notifier).markUnlocked();
      if (context.mounted) {
        showKoinToast(context, 'App lock on');
      }
      return;
    }

    final verified = await showVerifyAppLockPasswordDialog(
      context,
      storedHash: current.appLockPasswordHash,
      title: 'Turn Off Lock',
      subtitle: 'Enter your password.',
      confirmLabel: 'Turn Off',
    );
    if (verified != true || !context.mounted) return;
    await db.disableAppLock();
    if (context.mounted) {
      showKoinToast(context, 'App lock off');
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final current = settings;
    if (current == null) return;
    final verified = await showVerifyAppLockPasswordDialog(
      context,
      storedHash: current.appLockPasswordHash,
      title: 'Current Password',
      subtitle: 'Enter password to continue.',
      confirmLabel: 'Next',
    );
    if (verified != true || !context.mounted) return;

    final nextPassword = await showSetAppLockPasswordDialog(
      context,
      title: 'New Password',
      subtitle: 'At least 4 characters.',
      confirmLabel: 'Save',
    );
    if (nextPassword == null || !context.mounted) return;

    await ref.read(appDatabaseProvider).setAppLockPassword(
          passwordHash: hashAppLockPassword(nextPassword),
          enableLock: true,
        );
    ref.read(appLockStateProvider.notifier).markUnlocked();
    if (context.mounted) {
      showKoinToast(context, 'Password updated');
    }
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final db = ref.read(appDatabaseProvider);
    if (!enable) {
      await db.setAppLockBiometricEnabled(false);
      if (context.mounted) {
        showKoinToast(context, 'Fingerprint off');
      }
      return;
    }

    final ok = await ref.read(appLockStateProvider.notifier).confirmBiometric(
          reason: 'Confirm fingerprint',
        );
    if (!context.mounted) return;
    if (!ok) {
      showKoinToast(context, 'Fingerprint failed', isError: true);
      return;
    }
    await db.setAppLockBiometricEnabled(true);
    if (context.mounted) {
      showKoinToast(context, 'Fingerprint on');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.koinTheme;
    final bioAvailable =
        ref.watch(biometricAvailableProvider).valueOrNull ?? false;
    final lockEnabled = (settings?.appLockEnabled ?? false) &&
        (settings?.appLockPasswordHash?.isNotEmpty ?? false);
    final biometricEnabled = settings?.appLockBiometricEnabled ?? false;
    final timeoutSeconds = settings?.appLockTimeoutSeconds ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.pastelMint,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  lockEnabled ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 19,
                  color: t.onHero,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Security & App Lock',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: t.onHero,
                      ),
                    ),
                    Text(
                      lockEnabled ? 'On this phone' : 'Password & fingerprint',
                      style: TextStyle(
                        fontSize: 12,
                        color: t.onHero.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              key: const Key('app_lock_toggle'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                'App Lock',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: t.onHero,
                ),
              ),
              subtitle: Text(
                lockEnabled ? 'Asks on open' : 'Set password or PIN',
                style: TextStyle(
                  fontSize: 12,
                  color: t.onHero.withValues(alpha: 0.74),
                ),
              ),
              value: lockEnabled,
              onChanged: settings == null
                  ? null
                  : (v) => _toggleAppLock(context, ref, v),
            ),
          ),
          if (lockEnabled) ...[
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                key: const Key('app_lock_biometric_toggle'),
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Icon(Icons.fingerprint_rounded, size: 19, color: t.onHero),
                    const SizedBox(width: 6),
                    Text(
                      'Fingerprint Unlock',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: t.onHero,
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  bioAvailable ? 'Quick unlock' : 'Not set on phone',
                  style: TextStyle(
                    fontSize: 12,
                    color: t.onHero.withValues(alpha: 0.74),
                  ),
                ),
                value: biometricEnabled && bioAvailable,
                onChanged: bioAvailable
                    ? (v) => _toggleBiometric(context, ref, v)
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Auto-lock',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: t.onHero.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < kAppLockTimeoutOptions.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: i == kAppLockTimeoutOptions.length - 1 ? 0 : 6,
                      ),
                      child: GestureDetector(
                        key: Key(
                          'app_lock_timeout_${kAppLockTimeoutOptions[i].seconds}',
                        ),
                        onTap: () => ref
                            .read(appDatabaseProvider)
                            .setAppLockTimeoutSeconds(
                              kAppLockTimeoutOptions[i].seconds,
                            ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: timeoutSeconds ==
                                    kAppLockTimeoutOptions[i].seconds
                                ? t.inkStrong
                                : Colors.white.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              kAppLockTimeoutOptions[i].label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: timeoutSeconds ==
                                        kAppLockTimeoutOptions[i].seconds
                                    ? t.onInk
                                    : t.onHero,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('app_lock_change_password_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: t.onHero,
                      backgroundColor: Colors.white.withValues(alpha: 0.48),
                      side: BorderSide(color: t.onHero.withValues(alpha: 0.16)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _changePassword(context, ref),
                    icon: const Icon(Icons.password_rounded, size: 17),
                    label: const Text(
                      'Change Password',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('app_lock_now_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: t.inkStrong,
                    foregroundColor: t.onInk,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () =>
                      ref.read(appLockStateProvider.notifier).lockNow(),
                  icon: const Icon(Icons.lock_rounded, size: 16),
                  label: const Text('Lock Now'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
