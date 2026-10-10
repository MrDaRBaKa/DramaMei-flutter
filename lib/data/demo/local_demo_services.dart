// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/episode.dart';
import '../../domain/entities/series.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user.dart';
import '../../domain/interfaces/ad_gateway.dart';
import '../../domain/interfaces/auth_gateway.dart';
import '../../domain/interfaces/episode_entitlement_repository.dart';
import '../../domain/interfaces/episode_repository.dart';
import '../../domain/interfaces/episode_title_repository.dart';
import '../../domain/interfaces/favorites_repository.dart';
import '../../domain/interfaces/iap_gateway.dart';
import '../../domain/interfaces/reward_gateway.dart';
import '../../domain/interfaces/series_repository.dart';
import '../../domain/interfaces/social_actions_gateway.dart';
import '../../domain/interfaces/transaction_repository.dart';
import '../../domain/interfaces/user_repository.dart';
import '../../domain/interfaces/video_source.dart';
import '../../domain/interfaces/wallet_repository.dart';
import '../../domain/interfaces/watch_progress_repository.dart';
import 'demo_store.dart';

class LocalDemoAuthGateway implements AuthGateway {
  LocalDemoAuthGateway(this.store);
  final DemoStore store;

  @override
  AuthSession get currentUser => AuthSession(
        uid: store.user.id,
        email: store.user.email,
        displayName: store.user.displayName,
        isGuest: true,
      );
  @override
  Stream<AuthSession?> authStateChanges() => Stream.value(currentUser);
  @override
  Future<AuthSession> signInWithEmail(String email, String password) async =>
      currentUser;
  @override
  Future<AuthSession> registerWithEmail(String email, String password) async =>
      currentUser;
  @override
  Future<AuthSession> signInWithGoogle() async => currentUser;
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> sendEmailVerification() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteCurrentUser() async =>
      throw StateError('Demo Guest is temporary. Restart to reset demo data.');
}

class LocalDemoSeriesRepository implements SeriesRepository {
  LocalDemoSeriesRepository(this.store);
  final DemoStore store;
  @override
  Future<List<Series>> forYou({int limit = 20}) async =>
      List.unmodifiable(store.catalog.series.take(limit));
  @override
  Future<List<Series>> byCategory(Category category, {int limit = 20}) async {
    if ([Category.forYou, Category.newReleases, Category.hot]
        .contains(category)) {
      return forYou(limit: limit);
    }
    return List.unmodifiable(
      store.catalog.series
          .where(
            (series) => category == Category.vip
                ? series.isVip
                : series.category == category,
          )
          .take(limit),
    );
  }

  @override
  Future<Series> byId(String id) async => store.catalog.series.firstWhere(
        (series) => series.id == id,
        orElse: () => throw StateError('Demo series not found.'),
      );
}

class LocalDemoEpisodeRepository
    implements EpisodeRepository, EpisodeTitleRepository {
  LocalDemoEpisodeRepository(this.store);
  final DemoStore store;
  @override
  Future<Episode> byId(String id) async => store.episode(id);
  @override
  Future<String> titleFor(String episodeId) async =>
      store.catalog.episodeTitles[store.episode(episodeId).id]!;
  @override
  Future<List<Episode>> bySeriesId(String seriesId) async => List.unmodifiable(
        store.catalog.episodes
            .where((episode) => episode.seriesId == seriesId)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order)),
      );
}

class LocalDemoUserRepository implements UserRepository {
  LocalDemoUserRepository(this.store);
  final DemoStore store;
  void _requireUser(String id) {
    if (id != store.user.id) throw StateError('Demo user not found.');
  }

  @override
  Future<AppUser> byId(String id) async {
    _requireUser(id);
    return store.user;
  }

  @override
  Stream<AppUser> watch(String id) {
    _requireUser(id);
    return store.watch(() => store.user).distinct();
  }

  @override
  Future<void> createIfMissing(AppUser user) async => _requireUser(user.id);
  @override
  Future<void> setDailyCheckIn(String userId, DateTime at) async =>
      throw UnsupportedError('Use WalletRepository.claimDailyReward.');
  @override
  Future<void> saveSeries({
    required String userId,
    required String seriesId,
  }) async {
    _requireUser(userId);
    store.save(seriesId, saved: true);
  }

  @override
  Future<void> unsaveSeries({
    required String userId,
    required String seriesId,
  }) async {
    _requireUser(userId);
    store.save(seriesId, saved: false);
  }

  @override
  Future<void> deletePersonalData(String userId) async =>
      throw UnsupportedError('Restart the app to reset temporary demo data.');
  @override
  Future<void> grantDemoBonus({
    required String userId,
    required TxType type,
    required int amount,
    required String reference,
    DateTime? dailyCheckInAt,
  }) async =>
      throw UnsupportedError(
        'Demo credits use fixed WalletRepository commands.',
      );
}

class LocalDemoTransactionRepository implements TransactionRepository {
  LocalDemoTransactionRepository(this.store);
  final DemoStore store;
  @override
  Stream<List<Transaction>> watchForUser(String userId, {int limit = 50}) {
    if (userId != store.user.id) throw StateError('Demo user not found.');
    return store.watch(() => store.transactions.take(limit).toList());
  }
}

class LocalDemoWalletRepository implements WalletRepository {
  LocalDemoWalletRepository(this.store);
  final DemoStore store;
  @override
  Future<void> claimDailyReward() async => store.claimDaily();
  @override
  Future<void> claimSimulatedReward() async => store.claimReward();
  @override
  Stream<List<Transaction>> watchTransactions() =>
      store.watch(() => store.transactions);
  @override
  Stream<int> watchBalance() => store.watch(() => store.user.coins).distinct();
}

class LocalDemoEntitlementRepository implements EpisodeEntitlementRepository {
  LocalDemoEntitlementRepository(this.store);
  final DemoStore store;
  @override
  bool isUnlocked(String episodeId) =>
      store.user.unlockedEpisodeIds.contains(episodeId);
  @override
  Stream<Set<String>> watchUnlocked() =>
      store.watch(() => store.user.unlockedEpisodeIds.toSet());
  @override
  Future<void> unlock(String episodeId) async => store.unlock(episodeId);
}

class LocalDemoRewardGateway implements RewardGateway {
  LocalDemoRewardGateway(this.entitlements);
  final EpisodeEntitlementRepository entitlements;
  @override
  Future<void> unlockEpisode(String episodeId) =>
      entitlements.unlock(episodeId);
}

class LocalDemoFavoritesRepository implements FavoritesRepository {
  LocalDemoFavoritesRepository(this.store);
  final DemoStore store;
  @override
  Stream<List<String>> watchFavorites() =>
      store.watch(() => store.user.favoriteSeriesIds);
  @override
  Future<void> setSaved(String seriesId, {required bool saved}) async =>
      store.save(seriesId, saved: saved);
}

class LocalDemoSocialGateway implements SocialActionsGateway {
  LocalDemoSocialGateway(this.store, this.favorites);
  final DemoStore store;
  final FavoritesRepository favorites;
  @override
  Future<void> setSeriesSaved({
    required String seriesId,
    required bool saved,
  }) =>
      favorites.setSaved(seriesId, saved: saved);
  @override
  Future<void> setEpisodeLiked({
    required String episodeId,
    required bool liked,
  }) async =>
      store.setLiked(episodeId, liked: liked);
  @override
  Future<void> setSeriesFollowed({
    required String seriesId,
    required bool followed,
  }) async =>
      store.setFollowed(seriesId, followed: followed);
  @override
  Future<void> recordEpisodeShare({required String episodeId}) async =>
      store.episode(episodeId);
}

class LocalDemoWatchProgressRepository implements WatchProgressRepository {
  LocalDemoWatchProgressRepository(this.store);
  final DemoStore store;
  @override
  Stream<List<WatchProgress>> watchHistory() =>
      store.watch(() => store.history);
  @override
  Future<void> record(WatchProgress progress) async => store.record(progress);
}

class LocalDemoVideoSource implements VideoSource {
  LocalDemoVideoSource(this.store);
  final DemoStore store;
  @override
  Future<String> playableUrl({
    required String seriesId,
    required String episodeId,
    required String storagePath,
  }) async {
    final episode = store.episode(episodeId);
    if (episode.seriesId != seriesId ||
        storagePath != episode.videoUrl ||
        !store.canPlay(episodeId)) {
      throw StateError('Unlock this demo episode before playback.');
    }
    if (!storagePath.startsWith('asset://assets/demo/')) {
      throw StateError('Only bundled media is permitted in local demo.');
    }
    return storagePath;
  }
}

/// Implements the UI contract without loading or initializing an ad SDK.
class LocalDemoAdGateway implements AdGateway {
  @override
  AdStatus get currentStatus => const AdStatus.ready(isTestAd: true);
  @override
  Stream<AdStatus> get status => Stream.value(currentStatus);
  @override
  Future<void> initialize() async {}
  @override
  Future<void> preloadRewarded() async {}
  @override
  Future<int?> showRewarded() async => 12;
  @override
  Future<void> openAdInspector() async =>
      throw UnsupportedError('DEMO ONLY: no ad SDK.');
}

class LocalDemoIapGateway implements IapGateway {
  @override
  Future<void> initialize({
    required String appleApiKey,
    required String googleApiKey,
  }) async {}
  @override
  Future<List<IapOffering>> getOfferings() async => const [];
  @override
  Future<bool> purchase(String packageIdentifier) async => false;
  @override
  Future<bool> restorePurchases() async => false;
}
