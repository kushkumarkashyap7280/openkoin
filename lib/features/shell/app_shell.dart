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
  final List<String> _history = <String>[];
  bool _goingBack = false;

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location == widget.location) return;
    if (_goingBack) {
      _goingBack = false;
      return;
    }
    if (widget.location == '/') {
      _history.clear();
      return;
    }
    final existingIndex = _history.indexOf(widget.location);
    if (existingIndex != -1) {
      // Collapse loops such as /settings -> /updates -> /settings.
      _history.removeRange(existingIndex, _history.length);
      return;
    }
    if (_history.isEmpty || _history.last != oldWidget.location) {
      _history.add(oldWidget.location);
    }
  }

  void _handleSystemBack() {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
      return;
    }
    if (_history.isNotEmpty) {
      final previous = _history.removeLast();
      _goingBack = true;
      context.go(previous);
      return;
    }
    if (widget.location != '/') {
      _goingBack = true;
      context.go('/');
    }
  }

  String _titleForLocation(String location) {
    switch (location) {
      case '/plan':
      case '/budgets':
      case '/goals':
      case '/bills':
        return 'Plan';
      case '/people':
        return 'People';
      case '/transactions':
        return 'Transactions';
      case '/stats':
        return 'Summary';
      case '/vault':
        return 'Receipts';
      case '/data':
      case '/excel':
      case '/backup':
        return 'Backup';
      case '/updates':
        return 'Updates';
      case '/settings':
        return 'Settings';
      default:
        return 'OpenKoin';
    }
  }

  String _subtitleForLocation(String location) {
    switch (location) {
      case '/':
        return 'Money book';
      case '/plan':
      case '/budgets':
      case '/goals':
      case '/bills':
        return 'Limits, goals & bills';
      case '/people':
        return 'Money given & taken';
      case '/transactions':
        return 'Past entries';
      case '/stats':
        return 'Where money goes';
      case '/vault':
        return 'Saved bills & PDFs';
      case '/data':
      case '/excel':
      case '/backup':
        return 'Zip backup & Excel';
      case '/updates':
        return 'App version';
      default:
        return 'Theme, lock & budget';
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
        themeMode: t.palette.name,
      );
      HomeWidgetSync.sync(payload);
    }

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: t.isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: t.isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: t.isDark ? const Color(0xFF131924) : Colors.white,
      systemNavigationBarIconBrightness:
          t.isDark ? Brightness.light : Brightness.dark,
    );

    return PopScope(
      canPop: isHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
    ),
    );
  }
}
