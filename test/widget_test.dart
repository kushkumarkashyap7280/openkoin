import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/core/theme/openkoin_theme.dart';
import 'package:openkoin/core/theme/theme_controller.dart';
import 'package:openkoin/data/database/app_database.dart';
import 'package:openkoin/data/providers/database_providers.dart';
import 'package:openkoin/main.dart';

AppDatabase _createTestDb() => AppDatabase(NativeDatabase.memory());

Future<void> _disposeDbAndTree(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 10));
  await db.close();
}

void main() {
  testWidgets('Onboarding lets user type custom currency and opens Home shell',
      (tester) async {
    final db = _createTestDb();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const OpenKoinApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    // Step 1: Custom currency (no API)
    expect(find.text('Choose or Type Currency'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('currency_symbol_input')), '€');
    await tester.enterText(find.byKey(const Key('currency_code_input')), 'EUR');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2: Flexible Start From Today setup
    expect(find.text('Start From Today'), findsOneWidget);
    expect(find.byKey(const Key('onboarding_mode_daily')), findsOneWidget);
    expect(find.byKey(const Key('onboarding_mode_weekly')), findsOneWidget);
    expect(find.byKey(const Key('onboarding_mode_monthly')), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('monthly_target_input')), '30000');
    await tester.tap(find.text('Start Using OpenKoin'));
    await tester.pumpAndSettle();

    // Arrives at Home shell with persisted currency, target, and start-today strip
    expect(find.text('OpenKoin'), findsOneWidget);
    expect(find.textContaining('€30,000'), findsWidgets);
    expect(find.text('Left Today'), findsOneWidget);
    expect(find.textContaining('Started today'), findsOneWidget);
    expect(find.text('Not logged'), findsOneWidget);
    expect(find.text('Got Money'), findsOneWidget);
    expect(find.text('Spent'), findsWidgets);

    await _disposeDbAndTree(tester, db);
  });

  testWidgets('Onboarding Skip limit for now opens Home in tracking-only mode',
      (tester) async {
    final db = _createTestDb();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const OpenKoinApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding_skip_limit_button')));
    await tester.pumpAndSettle();

    expect(find.text('No limit set • Tap to set'), findsOneWidget);
    expect(find.text('Spent Today'), findsOneWidget);
    expect(find.textContaining('Started today'), findsOneWidget);

    await _disposeDbAndTree(tester, db);
  });

  testWidgets('Completed onboarding opens shell, dock tabs, and glass sidebar',
      (tester) async {
    final db = _createTestDb();
    await db.completeOnboarding(
      currencySymbol: '₹',
      currencyCode: 'INR',
      monthlyTarget: 25000,
      themePalette: 'midnightAurora',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const OpenKoinApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    expect(find.text('Left Today'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('See All'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('See All'));
    await tester.pumpAndSettle();
    expect(find.text('All Transactions'), findsOneWidget);

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.textContaining('Monthly Limits'), findsOneWidget);
    expect(find.text('No categories yet'), findsOneWidget);

    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Total Saved'), findsOneWidget);

    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Monthly Bills'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Recurring Bills'), findsNothing);
    expect(find.text('Savings Goals'), findsNothing);
    expect(find.text('App Updates'), findsNothing);
    expect(find.text('Data & Backup'), findsOneWidget);
    await tester.tap(find.text('Data & Backup').last);
    await tester.pumpAndSettle();
    expect(find.text('Backup (.zip)'), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.text('Create Backup (.zip)'), findsOneWidget);

    await tester.tap(find.text('Excel (.xlsx)'));
    await tester.pumpAndSettle();
    expect(find.text('Excel Sync (.xlsx)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spending Insights').last);
    await tester.pumpAndSettle();
    expect(find.text('Budget Pace'), findsOneWidget);
    expect(find.text('Category Breakdown'), findsOneWidget);
    expect(find.text('Paid By'), findsOneWidget);

    await _disposeDbAndTree(tester, db);
  });

  test('ThemePaletteNotifier stays on focused Light Mode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(themePaletteProvider),
      OpenKoinPalette.light,
    );
  });
}
