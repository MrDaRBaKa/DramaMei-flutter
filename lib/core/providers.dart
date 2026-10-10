// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'env/app_environment.dart';
import '../domain/entities/auth_session.dart';
import '../domain/interfaces/auth_gateway.dart';
import '../domain/interfaces/wallet_repository.dart';
import '../domain/interfaces/favorites_repository.dart';
import '../domain/interfaces/episode_entitlement_repository.dart';
import '../domain/interfaces/watch_progress_repository.dart';
import '../domain/entities/user.dart';
import '../domain/interfaces/ad_gateway.dart';
import '../domain/interfaces/episode_repository.dart';
import '../domain/interfaces/episode_title_repository.dart';
import '../domain/interfaces/iap_gateway.dart';
import '../domain/interfaces/reward_gateway.dart';
import '../domain/interfaces/series_repository.dart';
import '../domain/interfaces/social_actions_gateway.dart';
import '../domain/interfaces/transaction_repository.dart';
import '../domain/interfaces/user_repository.dart';
import '../domain/interfaces/video_source.dart';
import '../domain/interfaces/promotional_reel_repository.dart';

// === Foundational providers (always available) ===

// Executable startup must select an explicit independent composition.
// Development/production are reserved and have no implicit backend fallback.
final appEnvironmentProvider =
    Provider<AppEnvironment>((_) => AppEnvironment.development);
final isLocalDemoProvider = Provider<bool>(
  (ref) => ref.watch(appEnvironmentProvider) == AppEnvironment.localDemo,
);

T _requireComposition<T>() => throw StateError(
      'An explicit LOCAL_DEMO or LOCAL_API composition is required.',
    );

final authGatewayProvider = Provider<AuthGateway>(
  (_) => _requireComposition(),
);

final currentSessionProvider = StreamProvider<AuthSession?>((ref) {
  return ref.watch(authGatewayProvider).authStateChanges();
});

final walletRepositoryProvider = Provider<WalletRepository>(
  (_) => _requireComposition(),
);
final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (_) => _requireComposition(),
);
final episodeEntitlementRepositoryProvider =
    Provider<EpisodeEntitlementRepository>(
  (_) => _requireComposition(),
);
final watchProgressRepositoryProvider = Provider<WatchProgressRepository>(
  (_) => _requireComposition(),
);
final watchHistoryProvider = StreamProvider<List<WatchProgress>>(
  (ref) => ref.watch(watchProgressRepositoryProvider).watchHistory(),
);

final currentAppUserDocProvider = StreamProvider<AppUser?>((ref) {
  final auth = ref.watch(currentSessionProvider).value;
  if (auth == null) {
    return Stream.value(null);
  }
  return ref.watch(userRepositoryProvider).watch(auth.uid);
});

final seriesRepositoryProvider = Provider<SeriesRepository>(
  (_) => _requireComposition(),
);

final episodeRepositoryProvider = Provider<EpisodeRepository>(
  (_) => _requireComposition(),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (_) => _requireComposition(),
);

final userRepositoryProvider = Provider<UserRepository>(
  (_) => _requireComposition(),
);

final socialActionsGatewayProvider = Provider<SocialActionsGateway>(
  (_) => _requireComposition(),
);

final videoSourceProvider = Provider<VideoSource>(
  (_) => _requireComposition(),
);

final promotionalReelRepositoryProvider = Provider<PromotionalReelRepository>(
  (_) => throw StateError(
    'Promotional media requires an explicit independent composition.',
  ),
);
final promotionalReelsProvider =
    FutureProvider.autoDispose<List<PromotionalReel>>(
  (ref) => ref.watch(promotionalReelRepositoryProvider).list(),
);

final adGatewayProvider = Provider<AdGateway>(
  (_) => _requireComposition(),
);

final adStatusProvider = StreamProvider<AdStatus>((ref) {
  return ref.watch(adGatewayProvider).status;
});

final rewardGatewayProvider = Provider<RewardGateway>(
  (_) => _requireComposition(),
);

final iapGatewayProvider = Provider<IapGateway>(
  (_) => _requireComposition(),
);

// === Future providers (added in their respective milestones) ===
// M6: adminConfigGatewayProvider

final episodeTitleProvider = FutureProvider.family<String, String>((ref, id) {
  final repository = ref.watch(episodeRepositoryProvider);
  return repository is EpisodeTitleRepository
      ? (repository as EpisodeTitleRepository).titleFor(id)
      : Future.value('');
});
