import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/providers/database_providers.dart';
import '../../data/services/home_widget_sync.dart';
import '../../domain/home_widget_data.dart';
import '../../shared/widgets/openkoin_logo.dart';
import '../transactions/quick_add_sheet.dart';
import 'curvy_dock.dart';
import 'openkoin_drawer.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  String _titleForLocation(String location) {
    switch (location) {
      case '/plan':
      case '/budgets':
      case '/goals':
      case '/bills':
        return 'My Plan';
      case '/people':
        return 'People Ledger';
      case '/transactions':
        return 'All Transactions';
      case '/stats':
        return 'Spending Insights';
      case '/vault':
        return 'Receipt Vault';
      case '/data':
      case '/excel':
      case '/backup':
        return 'Data & Backup';
      case '/updates':
        return 'App Updates';
      case '/settings':
        return 'Preferences';
      default:
        return 'OpenKoin';
    }
  }

  String _subtitleForLocation(String location) {
    switch (location) {
      case '/':
        return '100% Offline • Personal Vault';
      case '/plan':
      case '/budgets':
      case '/goals':
      case '/bills':
        return 'Budgets, goals & fixed bills';
      case '/people':
        return 'Track who owes whom';
      case '/transactions':
        return 'Full history, search & filters';
      case '/stats':
        return 'Charts & spending summary';
      case '/vault':
        return 'Private receipts & PDFs';
      case '/data':
      case '/excel':
      case '/backup':
        return 'Backups (.zip) & Excel (.xlsx)';
      case '/updates':
        return 'Optional APK updates';
      default:
        return 'App lock, budget & currency';
    }
  }

  IconData _leadingIconForLocation(String location) {
    switch (location) {
      case '/plan':
      case '/budgets':
      case '/goals':
      case '/bills':
        return Icons.pie_chart_rounded;
      case '/people':
        return Icons.people_alt_rounded;
      case '/transactions':
        return Icons.receipt_long_rounded;
      case '/stats':
        return Icons.bar_chart_rounded;
      case '/vault':
        return Icons.attach_file_rounded;
      case '/data':
      case '/excel':
      case '/backup':
        return Icons.archive_rounded;
      case '/updates':
        return Icons.system_update_rounded;
      default:
        return Icons.tune_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final isHome = widget.location == '/';
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final bills = ref.watch(recurringBillsProvider).valueOrNull ?? const [];
    final allTx = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    if (settings != null) {
      final payload = buildHomeWidgetPayload(
        monthlyTarget: settings.monthlyTarget,
        bills: bills,
        allTransactions: allTx,
        now: DateTime.now(),
        trackingStartDate: settings.trackingStartDate,
      );
      HomeWidgetSync.sync(payload);
    }

    const overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Colors.transparent,
        endDrawer: OpenKoinDrawer(
          currentLocation: widget.location,
          onNavigate: (path) {
            Navigator.of(context).pop();
            context.go(path);
          },
        ),
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: t.backgroundGradient),
          child: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                      child: Row(
                        children: [
                          if (isHome)
                            const OpenKoinLogo(size: 44)
                          else
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: t.inkStrong,
                              ),
                              child: Icon(
                                _leadingIconForLocation(widget.location),
                                color: t.onInk,
                                size: 20,
                              ),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _titleForLocation(widget.location),
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    height: 1.15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _subtitleForLocation(widget.location),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: t.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () =>
                                _scaffoldKey.currentState?.openEndDrawer(),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.12),
                                ),
                              ),
                              child: const Icon(Icons.menu_rounded, size: 22),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: widget.child),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: CurvyTrapeziumDock(
                    location: widget.location,
                    onSelectTab: (path) => context.go(path),
                    onAddTap: () => showQuickAddSheet(context),
                    onMoreTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
