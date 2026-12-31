import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/app_lock_service.dart';
import '../lock/app_lock_controller.dart';
import '../lock/app_lock_dialogs.dart';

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
    final messenger = ScaffoldMessenger.of(context);

    if (enable) {
      final password = await showSetAppLockPasswordDialog(context);
      if (password == null || !context.mounted) return;
      final hash = hashAppLockPassword(password);
      await db.setAppLockPassword(passwordHash: hash, enableLock: true);
      ref.read(appLockStateProvider.notifier).markUnlocked();
      if (context.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('App lock enabled')),
        );
      }
      return;
    }

    final verified = await showVerifyAppLockPasswordDialog(
      context,
      storedHash: current.appLockPasswordHash,
      title: 'Disable App Lock',
      subtitle: 'Enter your current password to turn off app lock.',
      confirmLabel: 'Turn Off',
    );
    if (verified != true || !context.mounted) return;
    await db.disableAppLock();
    if (context.mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('App lock disabled')),
      );
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final current = settings;
    if (current == null) return;
    final verified = await showVerifyAppLockPasswordDialog(
      context,
      storedHash: current.appLockPasswordHash,
      title: 'Verify Current Password',
      subtitle: 'Confirm your existing password before setting a new one.',
      confirmLabel: 'Next',
    );
    if (verified != true || !context.mounted) return;

    final nextPassword = await showSetAppLockPasswordDialog(
      context,
      title: 'Change Password',
      subtitle: 'Choose a new password (at least 4 characters).',
      confirmLabel: 'Update',
    );
    if (nextPassword == null || !context.mounted) return;

    await ref.read(appDatabaseProvider).setAppLockPassword(
          passwordHash: hashAppLockPassword(nextPassword),
          enableLock: true,
        );
    ref.read(appLockStateProvider.notifier).markUnlocked();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('App lock password updated')),
      );
    }
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final db = ref.read(appDatabaseProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (!enable) {
      await db.setAppLockBiometricEnabled(false);
      if (context.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Fingerprint unlock turned off')),
        );
      }
      return;
    }

    final ok = await ref.read(appLockStateProvider.notifier).confirmBiometric(
          reason: 'Confirm your fingerprint to enable biometric unlock',
        );
    if (!context.mounted) return;
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Fingerprint verification cancelled or failed'),
        ),
      );
      return;
    }
    await db.setAppLockBiometricEnabled(true);
    if (context.mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Fingerprint unlock enabled')),
      );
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
                      lockEnabled
                          ? 'Protected locally on this device'
                          : 'Lock OpenKoin with password & fingerprint',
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
                lockEnabled
                    ? 'Password required on launch & resume'
                    : 'Set a password or PIN to protect your data',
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
                  bioAvailable
                      ? 'Unlock faster using fingerprint or biometric'
                      : 'No fingerprint or biometric enrolled on this device',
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
              'Auto-lock after leaving app',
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
