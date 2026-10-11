// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../app.dart';
import '../../features/auth/presentation/account_security_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/discover/presentation/discover_page.dart';
import '../../features/episode_player/presentation/episode_player_page.dart';
import '../../features/my_list/presentation/my_list_page.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/rewards/presentation/rewards_page.dart';
import '../../features/series_detail/presentation/series_detail_page.dart';
import '../../features/shorts/presentation/shorts_page.dart';
import '../../features/subscription/presentation/subscribe_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/about/presentation/about_page.dart';
import '../../features/wallet/presentation/wallet_page.dart';
import '../../features/profile/presentation/history_page.dart';

/// Set by [buildRouter]; used by splash to pick the post-animation route.
bool splashRequireAuth = false;
bool Function()? splashIsLoggedIn;
String splashLoggedOutLocation = '/onboarding';

GoRouter buildRouter({
  bool requireAuth = false,
  bool allowGuestCatalog = false,
  bool Function()? mustChangePassword,
  bool recordNavigation = true,
  bool Function()? isLoggedIn,
  Listenable? refreshListenable,
  String loggedOutLocation = '/onboarding',
}) {
  splashRequireAuth = requireAuth;
  splashIsLoggedIn = isLoggedIn;
  splashLoggedOutLocation = loggedOutLocation;
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    observers: [if (recordNavigation) _SentryRouteObserver()],
    redirect: (context, state) {
      if (!requireAuth) {
        return null;
      }

      final loggedIn = isLoggedIn?.call() ?? false;
      if (loggedIn && (mustChangePassword?.call() ?? false)) {
        return state.matchedLocation == '/account/security'
            ? null
            : '/account/security';
      }
      final publicCatalog = allowGuestCatalog &&
          (['/discover', '/shorts', '/subscribe', '/rewards']
                  .contains(state.matchedLocation) ||
              state.matchedLocation.startsWith('/series/') ||
              state.matchedLocation.startsWith('/player/'));
      if (publicCatalog) return null;
      final goingToLogin = state.matchedLocation == '/login';
      final goingToOnboarding = state.matchedLocation == '/onboarding';
      final goingToSplash = state.matchedLocation == '/splash';
      // Appearance settings contain no account data and can be opened at login.
      if (['/settings', '/about'].contains(state.matchedLocation)) return null;
      if (goingToSplash) {
        return null;
      }
      if (!loggedIn &&
          !goingToLogin &&
          !(goingToOnboarding && loggedOutLocation == '/onboarding')) {
        return loggedOutLocation;
      }
      if (loggedIn && (goingToLogin || goingToOnboarding)) {
        return '/discover';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/account/security',
        builder: (_, __) => const AccountSecurityPage(),
      ),
      GoRoute(
        path: '/about',
        builder: (_, __) => const LocalDemoFrame(child: AboutPage()),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const LocalDemoFrame(child: SettingsPage()),
      ),
      GoRoute(
        path: '/wallet',
        builder: (_, __) => const LocalDemoFrame(child: WalletPage()),
      ),
      GoRoute(
        path: '/history',
        builder: (_, __) => const LocalDemoFrame(child: HistoryPage()),
      ),
      GoRoute(
        path: '/player/:seriesId/:episodeId',
        builder: (_, state) => EpisodePlayerPage(
          seriesId: state.pathParameters['seriesId']!,
          episodeId: state.pathParameters['episodeId']!,
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/discover',
            builder: (_, __) => const DiscoverPage(),
          ),
          GoRoute(
            path: '/shorts',
            builder: (_, __) => const ShortsPage(),
          ),
          GoRoute(
            path: '/rewards',
            builder: (_, __) => const RewardsPage(),
          ),
          GoRoute(
            path: '/my-list',
            builder: (_, __) => const MyListPage(),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, __) => const ProfilePage(),
          ),
          GoRoute(
            path: '/series/:id',
            builder: (_, state) => SeriesDetailPage(
              seriesId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/splash',
        builder: (_, __) => const LocalDemoFrame(child: SplashPage()),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const LocalDemoFrame(child: OnboardingPage()),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LocalDemoFrame(child: LoginPage()),
      ),
      GoRoute(
        path: '/subscribe',
        builder: (_, __) => const LocalDemoFrame(child: SubscribePage()),
      ),
    ],
  );
}

class _SentryRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null) {
      Sentry.addBreadcrumb(
        Breadcrumb(
          category: 'navigation',
          data: {'to': name},
        ),
      );
    }
  }
}
