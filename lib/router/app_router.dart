import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/sign_in_screen.dart';
import '../features/commitments/commitments_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/today/today_screen.dart';
import '../features/wallet/wallet_screen.dart';
import '../shared/providers/auth_providers.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const today = '/hari-ini';
  static const wallet = '/dompet';
  static const commitments = '/komitmen';
  static const insights = '/bedah';
  static const settings = '/pengaturan';
  static const signIn = '/masuk';
}

/// Memicu redirect ulang saat status login berubah.
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref
    ..listen(authUserProvider, (_, _) => refresh.ping())
    ..onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.today,
    refreshListenable: refresh,
    redirect: (context, state) {
      if (!ref.read(firebaseEnabledProvider)) return null;
      final auth = ref.read(authUserProvider);
      if (auth.isLoading) return null;
      final signedIn = auth.value != null;
      final atSignIn = state.matchedLocation == AppRoutes.signIn;
      if (!signedIn) return atSignIn ? null : AppRoutes.signIn;
      if (atSignIn) return AppRoutes.today;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (_, _) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wallet,
                builder: (_, _) => const WalletScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.commitments,
                builder: (_, _) => const CommitmentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.insights,
                builder: (_, _) => const InsightsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
});
