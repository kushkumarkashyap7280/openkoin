import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/backup/data_backup_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/people/people_screen.dart';
import '../../features/plan/plan_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/stats/stats_screen.dart';
import '../../features/transactions/all_transactions_screen.dart';
import '../../features/updates/updates_screen.dart';
import '../../features/vault/vault_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/plan',
            builder: (context, state) => const PlanScreen(initialTab: 0),
          ),
          GoRoute(
            path: '/budgets',
            builder: (context, state) => const PlanScreen(initialTab: 0),
          ),
          GoRoute(
            path: '/people',
            builder: (context, state) => const PeopleScreen(),
          ),
          GoRoute(
            path: '/transactions',
            builder: (context, state) => const AllTransactionsScreen(),
          ),
          GoRoute(
            path: '/stats',
            builder: (context, state) => const StatsScreen(),
          ),
          GoRoute(
            path: '/bills',
            builder: (context, state) => const PlanScreen(initialTab: 2),
          ),
          GoRoute(
            path: '/goals',
            builder: (context, state) => const PlanScreen(initialTab: 1),
          ),
          GoRoute(
            path: '/vault',
            builder: (context, state) => const VaultScreen(),
          ),
          GoRoute(
            path: '/data',
            builder: (context, state) => const DataBackupScreen(initialTab: 0),
          ),
          GoRoute(
            path: '/excel',
            builder: (context, state) => const DataBackupScreen(initialTab: 1),
          ),
          GoRoute(
            path: '/backup',
            builder: (context, state) => const DataBackupScreen(initialTab: 0),
          ),
          GoRoute(
            path: '/updates',
            builder: (context, state) => const UpdatesScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
