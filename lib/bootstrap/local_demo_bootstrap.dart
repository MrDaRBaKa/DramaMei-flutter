// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/env/app_environment.dart';
import '../core/providers.dart';
import '../data/demo/demo_store.dart';
import '../data/demo/demo_promotional_reels.dart';
import '../data/demo/local_demo_services.dart';

/// All demo services share the same store; no production SDK is constructed.
List<Override> localDemoOverrides(DemoStore store) {
  final entitlements = LocalDemoEntitlementRepository(store);
  final favorites = LocalDemoFavoritesRepository(store);
  return [
    appEnvironmentProvider.overrideWithValue(AppEnvironment.localDemo),
    authGatewayProvider.overrideWithValue(LocalDemoAuthGateway(store)),
    currentSessionProvider.overrideWith(
      (ref) => ref.watch(authGatewayProvider).authStateChanges(),
    ),
    seriesRepositoryProvider
        .overrideWithValue(LocalDemoSeriesRepository(store)),
    episodeRepositoryProvider
        .overrideWithValue(LocalDemoEpisodeRepository(store)),
    userRepositoryProvider.overrideWithValue(LocalDemoUserRepository(store)),
    transactionRepositoryProvider
        .overrideWithValue(LocalDemoTransactionRepository(store)),
    walletRepositoryProvider
        .overrideWithValue(LocalDemoWalletRepository(store)),
    episodeEntitlementRepositoryProvider.overrideWithValue(entitlements),
    favoritesRepositoryProvider.overrideWithValue(favorites),
    watchProgressRepositoryProvider
        .overrideWithValue(LocalDemoWatchProgressRepository(store)),
    socialActionsGatewayProvider
        .overrideWithValue(LocalDemoSocialGateway(store, favorites)),
    rewardGatewayProvider
        .overrideWithValue(LocalDemoRewardGateway(entitlements)),
    videoSourceProvider.overrideWithValue(LocalDemoVideoSource(store)),
    promotionalReelRepositoryProvider
        .overrideWithValue(DemoPromotionalReels(store.catalog)),
    adGatewayProvider.overrideWithValue(LocalDemoAdGateway()),
    iapGatewayProvider.overrideWithValue(LocalDemoIapGateway()),
  ];
}

/// Fail closed on accidental Dart HTTP usage, including image/media URLs.
class OfflineHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network access is disabled in LOCAL_DEMO.');
}
