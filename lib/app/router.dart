import 'package:go_router/go_router.dart';
import 'package:lisco_scanner/features/card_review/presentation/card_review_screen.dart';
import 'package:lisco_scanner/features/scan/presentation/scan_screen.dart';
import 'package:lisco_scanner/features/settings/presentation/settings_screen.dart';

class AppRoutes {
  static const String settings = '/settings';
  static const String scan = '/scan';
  static const String review = '/review';
}

GoRouter createRouter({required String initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.scan,
        builder: (context, state) => const ScanScreen(),
      ),
      GoRoute(
        path: AppRoutes.review,
        builder: (context, state) => const CardReviewScreen(),
      ),
    ],
  );
}

