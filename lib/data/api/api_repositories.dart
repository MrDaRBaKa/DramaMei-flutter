// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/transaction.dart';
import '../../domain/entities/user.dart';
import '../../domain/interfaces/episode_entitlement_repository.dart';
import '../../domain/interfaces/favorites_repository.dart';
import '../../domain/interfaces/reward_gateway.dart';
import '../../domain/interfaces/social_actions_gateway.dart';
import '../../domain/interfaces/transaction_repository.dart';
import '../../domain/interfaces/user_repository.dart';
import '../../domain/interfaces/video_source.dart';
import '../../domain/interfaces/wallet_repository.dart';
import '../../domain/interfaces/watch_progress_repository.dart';
import 'api_client.dart';
import 'api_session.dart';

class ApiUserRepository implements UserRepository {
  ApiUserRepository(this.session);
  final ApiSession session;
  @override
  Future<AppUser> byId(String id) async {
    await session.refresh();
    if (session.user?.id != id) throw const ApiFailure('UNAUTHENTICATED');
    return session.user!;
  }

  @override
  Stream<AppUser> watch(String id) => session
      .watch(() => session.user)
      .where((u) => u?.id == id)
      .map((u) => u!);
  @override
  Future<void> createIfMissing(AppUser user) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> saveSeries({required String userId, required String seriesId}) =>
      session.setSaved(seriesId, true);
  @override
  Future<void> unsaveSeries({
    required String userId,
    required String seriesId,
  }) =>
      session.setSaved(seriesId, false);
  @override
  Future<void> setDailyCheckIn(String userId, DateTime at) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> deletePersonalData(String userId) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> grantDemoBonus({
    required String userId,
    required TxType type,
    required int amount,
    required String reference,
    DateTime? dailyCheckInAt,
  }) async =>
      throw const ApiFailure('UNSUPPORTED');
}

class ApiWalletRepository implements WalletRepository, TransactionRepository {
  ApiWalletRepository(this.session);
  final ApiSession session;
  @override
  Stream<int> watchBalance() => session
      .watch(() => (session.user?.coins ?? 0) + (session.user?.bonus ?? 0));
  @override
  Stream<List<Transaction>> watchTransactions() =>
      session.watch(() => session.transactions);
  @override
  Stream<List<Transaction>> watchForUser(String userId, {int limit = 50}) =>
      session.watch(
        () => session.user?.id == userId
            ? session.transactions.take(limit).toList()
            : <Transaction>[],
      );
  @override
  Future<void> claimDailyReward() async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> claimSimulatedReward() async =>
      throw const ApiFailure('UNSUPPORTED');
}

class ApiEntitlementRepository
    implements EpisodeEntitlementRepository, RewardGateway {
  ApiEntitlementRepository(this.session);
  final ApiSession session;
  @override
  bool isUnlocked(String episodeId) =>
      session.user?.unlockedEpisodeIds.contains(episodeId) ?? false;
  @override
  Stream<Set<String>> watchUnlocked() =>
      session.watch(() => session.user?.unlockedEpisodeIds.toSet() ?? {});
  @override
  Future<void> unlock(String episodeId) => session.unlock(episodeId);
  @override
  Future<void> unlockEpisode(String episodeId) => unlock(episodeId);
}

class ApiFavoritesRepository
    implements FavoritesRepository, SocialActionsGateway {
  ApiFavoritesRepository(this.session);
  final ApiSession session;
  @override
  Stream<List<String>> watchFavorites() =>
      session.watch(() => session.user?.favoriteSeriesIds ?? []);
  @override
  Future<void> setSaved(String seriesId, {required bool saved}) =>
      session.setSaved(seriesId, saved);
  @override
  Future<void> setSeriesSaved({
    required String seriesId,
    required bool saved,
  }) =>
      setSaved(seriesId, saved: saved);
  @override
  Future<void> setEpisodeLiked({
    required String episodeId,
    required bool liked,
  }) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> recordEpisodeShare({required String episodeId}) async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> setSeriesFollowed({
    required String seriesId,
    required bool followed,
  }) async =>
      throw const ApiFailure('UNSUPPORTED');
}

class ApiProgressRepository implements WatchProgressRepository {
  ApiProgressRepository(this.session);
  final ApiSession session;
  @override
  Stream<List<WatchProgress>> watchHistory() =>
      session.watch(() => session.history);
  @override
  Future<void> record(WatchProgress progress) =>
      session.recordProgress(progress);
}

class ApiVideoSource implements VideoSource {
  ApiVideoSource(this.api);
  final ApiClient api;
  @override
  Future<String> playableUrl({
    required String seriesId,
    required String episodeId,
    required String storagePath,
  }) async {
    await api.request(
      'POST',
      'episodes/$episodeId/playback',
      authenticated: api.token != null,
    );
    // Fail closed even if an unexpected server claims success: signing is future work.
    throw const ApiFailure('MEDIA_NOT_CONFIGURED', status: 503);
  }
}
