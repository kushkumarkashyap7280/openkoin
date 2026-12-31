import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/openkoin_theme.dart';
import 'data/providers/database_providers.dart';
import 'features/lock/app_lock_controller.dart';
import 'features/lock/app_lock_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: OpenKoinApp()));
}

class OpenKoinApp extends ConsumerStatefulWidget {
  const OpenKoinApp({super.key});

  @override
  ConsumerState<OpenKoinApp> createState() => _OpenKoinAppState();
}

class _OpenKoinAppState extends ConsumerState<OpenKoinApp>
    with WidgetsBindingObserver {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.delayed(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(settingsStreamProvider).valueOrNull;
    if (settings == null) return;
    if (!settings.appLockEnabled) return;

    final notifier = ref.read(appLockStateProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      notifier.onAppResumed(settings: settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsStreamProvider);
    final lockState = ref.watch(appLockStateProvider);
    final theme = OpenKoinThemeTokens.buildThemeData();

    if (!_splashDone) {
      return MaterialApp(
        title: 'OpenKoin',
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: const OpenKoinSplashScreen(),
      );
    }

    return settingsAsync.when(
      loading: () => MaterialApp(
        title: 'OpenKoin',
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: const OpenKoinSplashScreen(),
      ),
      error: (err, _) => MaterialApp(
        title: 'OpenKoin',
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Scaffold(
          body: Center(child: Text('Database error: $err')),
        ),
      ),
      data: (settings) {
        if (!settings.onboardingCompleted) {
          return MaterialApp(
            title: 'OpenKoin',
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: const OnboardingScreen(),
          );
        }

        final hasPassword = settings.appLockPasswordHash != null &&
            settings.appLockPasswordHash!.isNotEmpty;
        if (settings.appLockEnabled && hasPassword && !lockState.isUnlocked) {
          return MaterialApp(
            title: 'OpenKoin',
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: AppLockScreen(settings: settings),
          );
        }

        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          title: 'OpenKoin',
          debugShowCheckedModeBanner: false,
          theme: theme,
          routerConfig: router,
        );
      },
    );
  }
}
