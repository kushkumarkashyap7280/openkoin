import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/data/providers/database_providers.dart';
import 'package:openkoin/domain/app_lock_service.dart';
import 'package:openkoin/features/lock/app_lock_controller.dart';
import 'package:openkoin/main.dart';

class _FakeBiometricService implements BiometricAuthService {
  _FakeBiometricService({
    this.available = true,
    this.authResult = true,
  });

  bool available;
  bool authResult;
  int authenticateCalls = 0;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authenticateCalls++;
    return authResult;
  }
}

AppDatabase _createTestDb() => AppDatabase(NativeDatabase.memory());

Future<void> _disposeDbAndTree(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 10));
  await db.close();
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required AppDatabase db,
  required BiometricAuthService bio,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        biometricAuthServiceProvider.overrideWithValue(bio),
      ],
      child: const OpenKoinApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 1000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'App Lock screen blocks app on launch and unlocks with password',
      (tester) async {
    final db = _createTestDb();
    await db.completeOnboarding(
      currencySymbol: '₹',
      currencyCode: 'INR',
      monthlyTarget: 25000,
      themePalette: 'light',
    );
    await db.setAppLockPassword(
      passwordHash: hashAppLockPassword('MyPass99', iterations: 200),
      enableLock: true,
    );

    final bio = _FakeBiometricService(available: false);
    await _pumpApp(tester, db: db, bio: bio);

    // Locked screen shown, Home hidden
    expect(find.text('OpenKoin is locked'), findsOneWidget);
    expect(find.text('Left Today'), findsNothing);
    expect(find.byKey(const Key('app_lock_fingerprint_button')), findsNothing);

    // Wrong password rejected
    await tester.enterText(
      find.byKey(const Key('app_lock_password_input')),
      'WrongPass',
    );
    await tester.tap(find.byKey(const Key('app_lock_unlock_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_lock_error_text')), findsOneWidget);
    expect(find.text('OpenKoin is locked'), findsOneWidget);

    // Correct password unlocks Home
    await tester.enterText(
      find.byKey(const Key('app_lock_password_input')),
      'MyPass99',
    );
    await tester.tap(find.byKey(const Key('app_lock_unlock_button')));
    await tester.pumpAndSettle();
    expect(find.text('Left Today'), findsOneWidget);

    await _disposeDbAndTree(tester, db);
  });

  testWidgets('Fingerprint unlock auto-prompts once and unlocks via button',
      (tester) async {
    final db = _createTestDb();
    await db.completeOnboarding(
      currencySymbol: '₹',
      currencyCode: 'INR',
      monthlyTarget: 25000,
      themePalette: 'light',
    );
    await db.setAppLockPassword(
      passwordHash: hashAppLockPassword('1234', iterations: 200),
      enableLock: true,
    );
    await db.setAppLockBiometricEnabled(true);

    // First auto-prompt cancelled/fails so lock screen stays visible
    final bio = _FakeBiometricService(available: true, authResult: false);
    await _pumpApp(tester, db: db, bio: bio);

    expect(find.text('OpenKoin is locked'), findsOneWidget);
    expect(find.byKey(const Key('app_lock_fingerprint_button')), findsOneWidget);
    expect(bio.authenticateCalls, 1);

    // Now user succeeds via Fingerprint button
    bio.authResult = true;
    await tester.tap(find.byKey(const Key('app_lock_fingerprint_button')));
    await tester.pumpAndSettle();

    expect(bio.authenticateCalls, 2);
    expect(find.text('Left Today'), findsOneWidget);

    await _disposeDbAndTree(tester, db);
  });

  testWidgets(
      'Settings flow enables password lock, fingerprint, timeout, locks now, and disables',
      (tester) async {
    final db = _createTestDb();
    await db.completeOnboarding(
      currencySymbol: '₹',
      currencyCode: 'INR',
      monthlyTarget: 25000,
      themePalette: 'light',
    );

    final bio = _FakeBiometricService(available: true, authResult: true);
    await _pumpApp(tester, db: db, bio: bio);

    // Open drawer via bottom More tab -> tap Settings
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    final drawerItem = find.text('Settings');
    await tester.ensureVisible(drawerItem);
    await tester.pumpAndSettle();
    await tester.tap(drawerItem);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings_row_security')));
    await tester.pumpAndSettle();
    expect(find.text('Security & App Lock'), findsOneWidget);

    // Turn ON App Lock
    await tester.tap(find.byKey(const Key('app_lock_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Set App Password'), findsOneWidget);

    // Validation: too short
    await tester.enterText(find.byKey(const Key('set_password_input')), '12');
    await tester.enterText(find.byKey(const Key('confirm_password_input')), '12');
    await tester.tap(find.byKey(const Key('set_password_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Password must be at least 4 characters.'), findsOneWidget);

    // Validation: mismatch
    await tester.enterText(find.byKey(const Key('set_password_input')), 'safe99');
    await tester.enterText(
      find.byKey(const Key('confirm_password_input')),
      'safe88',
    );
    await tester.tap(find.byKey(const Key('set_password_save_button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('do not match'), findsOneWidget);

    // Valid password enables App Lock without kicking user out
    await tester.enterText(
      find.byKey(const Key('confirm_password_input')),
      'safe99',
    );
    await tester.tap(find.byKey(const Key('set_password_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Fingerprint Unlock'), findsOneWidget);

    var settings = await db.getSettings();
    expect(settings.appLockEnabled, isTrue);
    expect(verifyAppLockPassword('safe99', settings.appLockPasswordHash), isTrue);

    // Enable Fingerprint Unlock (verifies via fake biometric)
    await tester.tap(find.byKey(const Key('app_lock_biometric_toggle')));
    await tester.pumpAndSettle();
    settings = await db.getSettings();
    expect(settings.appLockBiometricEnabled, isTrue);

    // Change timeout to 1m
    await tester.tap(find.byKey(const Key('app_lock_timeout_60')));
    await tester.pumpAndSettle();
    settings = await db.getSettings();
    expect(settings.appLockTimeoutSeconds, 60);

    // Change Password
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const Key('app_lock_change_password_button'))),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_lock_change_password_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('verify_password_input')),
      'safe99',
    );
    await tester.tap(find.byKey(const Key('verify_password_confirm_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('set_password_input')), 'newPass1');
    await tester.enterText(
      find.byKey(const Key('confirm_password_input')),
      'newPass1',
    );
    await tester.tap(find.byKey(const Key('set_password_save_button')));
    await tester.pumpAndSettle();

    settings = await db.getSettings();
    expect(verifyAppLockPassword('newPass1', settings.appLockPasswordHash), isTrue);
    expect(verifyAppLockPassword('safe99', settings.appLockPasswordHash), isFalse);

    // Tap Lock Now -> lock screen appears
    await tester.tap(find.byKey(const Key('app_lock_now_button')));
    await tester.pumpAndSettle();
    expect(find.text('OpenKoin is locked'), findsOneWidget);

    // Unlock with new password -> returns to clean Settings hub
    await tester.enterText(
      find.byKey(const Key('app_lock_password_input')),
      'newPass1',
    );
    await tester.tap(find.byKey(const Key('app_lock_unlock_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_row_security')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings_row_security')));
    await tester.pumpAndSettle();
    expect(find.text('Security & App Lock'), findsOneWidget);

    // Disable App Lock requires current password
    await tester.tap(find.byKey(const Key('app_lock_toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('verify_password_input')),
      'badPass',
    );
    await tester.tap(find.byKey(const Key('verify_password_confirm_button')));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect password.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('verify_password_input')),
      'newPass1',
    );
    await tester.tap(find.byKey(const Key('verify_password_confirm_button')));
    await tester.pumpAndSettle();

    settings = await db.getSettings();
    expect(settings.appLockEnabled, isFalse);
    expect(settings.appLockPasswordHash, isNull);
    expect(settings.appLockBiometricEnabled, isFalse);

    await _disposeDbAndTree(tester, db);
  });
}
