import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/onboarding_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/capture/capture_bottom_sheet.dart';
import '../features/commitments/commitments_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/settings/changelog_screen.dart';
import '../features/settings/customization_screen.dart';
import '../features/settings/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/today/mutations_screen.dart';
import '../features/today/today_screen.dart';
import '../features/wallet/split_bill_screen.dart';
import '../features/wallet/wallet_screen.dart';
import '../shared/providers/auth_providers.dart';
import '../shared/providers/finance_providers.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const today = '/hari-ini';
  static const wallet = '/dompet';
  static const commitments = '/komitmen';
  static const insights = '/bedah';
  static const settings = '/pengaturan';
  static const profile = '/profil';
  static const customization = '/kustomisasi';
  static const changelog = '/changelog';
  static const about = '/tentang';
  static const mutations = '/mutasi';
  static const splitBill = '/patungan';
  static const signIn = '/masuk';
  static const onboarding = '/mulai';

  /// Deep link `akarsaku://app/capture` (Action Button / Back Tap / Shortcuts).
  static const capture = '/capture';
}

/// Memicu redirect ulang saat status login berubah.
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref
    ..listen(authUserProvider, (_, _) => refresh.ping())
    ..listen(
      financeProvider.select((s) => (s.isLoaded, s.needsOnboarding)),
      (_, _) => refresh.ping(),
    )
    ..onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.today,
    refreshListenable: refresh,
    redirect: (context, state) {
      if (!ref.read(firebaseEnabledProvider)) return null;
      final auth = ref.read(authUserProvider);
      if (auth.isLoading) return null;
      final signedIn = auth.value != null;
      final loc = state.matchedLocation;
      final atSignIn = loc == AppRoutes.signIn;
      final atOnboarding = loc == AppRoutes.onboarding;
      if (!signedIn) return atSignIn ? null : AppRoutes.signIn;

      final fs = ref.read(financeProvider);
      if (fs.isLoaded && fs.needsOnboarding) {
        return atOnboarding ? null : AppRoutes.onboarding;
      }
      if (atSignIn || (atOnboarding && fs.isLoaded)) return AppRoutes.today;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.capture,
        redirect: (_, _) {
          ref.read(captureRequestProvider.notifier).request();
          return AppRoutes.today;
        },
      ),
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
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
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.customization,
        builder: (_, _) => const CustomizationScreen(),
      ),
      GoRoute(
        path: AppRoutes.changelog,
        builder: (_, _) => const ChangelogScreen(),
      ),
      GoRoute(path: AppRoutes.about, builder: (_, _) => const AboutScreen()),
      GoRoute(
        path: AppRoutes.mutations,
        builder: (_, state) => MutationsScreen(
          initialAccountId: state.uri.queryParameters['accountId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.splitBill,
        builder: (_, _) => const SplitBillScreen(),
      ),
    ],
  );
});
