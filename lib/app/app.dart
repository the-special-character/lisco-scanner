import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lisco_scanner/app/router.dart';
import 'package:lisco_scanner/core/theme/app_theme.dart';
import 'package:lisco_scanner/features/settings/providers/settings_provider.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsProvider);

    if (settingsState.isLoading) {
      return MaterialApp(
        title: 'Lisco Scanner',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const Scaffold(
          body: SafeArea(
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    final initialLocation = settingsState.hasCredentials
        ? AppRoutes.scan
        : AppRoutes.settings;

    final router = createRouter(initialLocation: initialLocation);

    return MaterialApp.router(
      title: 'Lisco Scanner',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

