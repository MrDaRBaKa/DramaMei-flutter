// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/env/app_environment.dart';
import '../core/providers.dart';
import '../data/api/api_catalog.dart';
import '../data/api/api_client.dart';
import '../data/api/api_promotional_reels.dart';
import '../data/api/api_repositories.dart';
import '../data/api/api_session.dart';
import '../data/api/secure_session_store.dart';
import '../domain/interfaces/ad_gateway.dart';
import '../domain/interfaces/iap_gateway.dart';

final apiSessionProvider = Provider<ApiSession>(
  (_) => throw StateError('LOCAL_API is not initialized.'),
);
final apiSeriesProvider = Provider<ApiSeriesRepository>(
  (ref) => ref.watch(seriesRepositoryProvider) as ApiSeriesRepository,
);
final isLocalApiProvider = Provider<bool>(
  (ref) => switch (ref.watch(appEnvironmentProvider)) {
    AppEnvironment.localApi || AppEnvironment.production => true,
    _ => false,
  },
);

class LocalApiComposition {
  LocalApiComposition(
    ApiConfig config, {
    SecureSessionStore? storage,
    ApiTransport? transport,
    this.environment = AppEnvironment.localApi,
  }) {
    if (environment != AppEnvironment.localApi &&
        environment != AppEnvironment.production) {
      throw ArgumentError('API composition requires local_api or production.');
    }
    if (environment == AppEnvironment.production &&
        config.origin.scheme != 'https') {
      throw ArgumentError(
        'Production composition requires the HTTPS API configuration.',
      );
    }
    client = ApiClient(config, transport: transport);
    series = ApiSeriesRepository(client);
    episodes = ApiEpisodeRepository(client);
    session = ApiSession(
      client,
      storage ?? NativeSecureSessionStore(config.base.toString()),
      episodes,
    );
  }
  late final ApiClient client;
  late final ApiSeriesRepository series;
  late final ApiEpisodeRepository episodes;
  late final ApiSession session;
  final AppEnvironment environment;
  List<Override> get overrides {
    final wallet = ApiWalletRepository(session);
    final entitlements = ApiEntitlementRepository(session);
    final favorites = ApiFavoritesRepository(session);
    return [
      appEnvironmentProvider.overrideWithValue(environment),
      apiSessionProvider.overrideWithValue(session),
      authGatewayProvider.overrideWithValue(session),
      seriesRepositoryProvider.overrideWithValue(series),
      episodeRepositoryProvider.overrideWithValue(episodes),
      userRepositoryProvider.overrideWithValue(ApiUserRepository(session)),
      walletRepositoryProvider.overrideWithValue(wallet),
      transactionRepositoryProvider.overrideWithValue(wallet),
      episodeEntitlementRepositoryProvider.overrideWithValue(entitlements),
      rewardGatewayProvider.overrideWithValue(entitlements),
      favoritesRepositoryProvider.overrideWithValue(favorites),
      socialActionsGatewayProvider.overrideWithValue(favorites),
      watchProgressRepositoryProvider
          .overrideWithValue(ApiProgressRepository(session)),
      videoSourceProvider.overrideWithValue(ApiVideoSource(client)),
      promotionalReelRepositoryProvider
          .overrideWithValue(ApiPromotionalReels(client)),
      adGatewayProvider.overrideWithValue(DisabledApiAds()),
      iapGatewayProvider.overrideWithValue(DisabledApiPurchases()),
    ];
  }
}

class DisabledApiAds implements AdGateway {
  @override
  AdStatus get currentStatus => const AdStatus(
        phase: AdPhase.unavailable,
        message: 'Advertisements are disabled in LOCAL_API.',
      );
  @override
  Stream<AdStatus> get status => Stream.value(currentStatus);
  @override
  Future<void> initialize() async {}
  @override
  Future<void> preloadRewarded() async {}
  @override
  Future<int?> showRewarded() async => throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> openAdInspector() async => throw const ApiFailure('UNSUPPORTED');
}

class DisabledApiPurchases implements IapGateway {
  @override
  Future<void> initialize({
    required String appleApiKey,
    required String googleApiKey,
  }) async {}
  @override
  Future<List<IapOffering>> getOfferings() async => [];
  @override
  Future<bool> purchase(String packageIdentifier) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<bool> restorePurchases() async =>
      throw const ApiFailure('UNSUPPORTED');
}
