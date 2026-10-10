import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/env/app_environment.dart';
import 'package:dramamei/core/env/env.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/data/demo/local_demo_services.dart';
import 'package:dramamei/domain/entities/category.dart';
import 'package:dramamei/domain/entities/transaction.dart';
import 'package:dramamei/domain/interfaces/watch_progress_repository.dart';
import 'package:dramamei/features/episode_player/application/episode_access.dart';

void main() {
  late DemoStore store;
  late ProviderContainer container;
  setUp(() {
    store = DemoStore(clock: () => DateTime.utc(2026, 10, 8, 12));
    container = ProviderContainer(overrides: localDemoOverrides(store));
  });
  tearDown(() async {
    container.dispose();
    await store.dispose();
  });

  test('default startup is local demo and rejects unknown environments', () {
    expect(Env.fromDefines().appEnvironment, AppEnvironment.localDemo);
    expect(parseAppEnvironment('development'), AppEnvironment.development);
    expect(parseAppEnvironment('production'), AppEnvironment.production);
    expect(() => parseAppEnvironment('dev'), throwsArgumentError);
  });
  test('demo composition initializes with independent guest services',
      () async {
    final session = await container.read(currentSessionProvider.future);
    expect(session!.isGuest, isTrue);
    final user = await container.read(currentAppUserDocProvider.future);
    expect(user!.id, session.uid);
    expect(user.coins, 120);
  });
  test('demo binds its own auth, wallet and video services', () {
    expect(container.read(authGatewayProvider), isA<LocalDemoAuthGateway>());
    expect(container.read(walletRepositoryProvider),
        isA<LocalDemoWalletRepository>(),);
    expect(container.read(videoSourceProvider), isA<LocalDemoVideoSource>());
  });
  test('three original fictional series use bundled artwork', () async {
    final series = await container.read(seriesRepositoryProvider).forYou();
    expect(series, hasLength(3));
    expect(
      series.every(
        (item) =>
            item.description.isNotEmpty && item.coverUrl.startsWith('asset://'),
      ),
      isTrue,
    );
  });
  test('category filtering and catalog limits are respected', () async {
    final repository = container.read(seriesRepositoryProvider);
    expect(await repository.forYou(limit: 2), hasLength(2));
    expect(await repository.byCategory(Category.scary), hasLength(1));
    expect(await repository.byCategory(Category.vip), isEmpty);
  });
  test('each series has five titled episodes in ascending order', () async {
    final episodes = container.read(episodeRepositoryProvider);
    for (final series in store.catalog.series) {
      final rows = await episodes.bySeriesId(series.id);
      expect(rows.map((row) => row.order), [1, 2, 3, 4, 5]);
      expect(
        store.catalog.episodeTitles.values.every((title) => title.isNotEmpty),
        isTrue,
      );
    }
  });
  test('guest auth never requires credentials or Google', () async {
    final auth = container.read(authGatewayProvider);
    expect((await auth.signInWithGoogle())!.isGuest, isTrue);
    await auth.signOut();
    expect(auth.currentUser!.uid, 'demo-guest');
  });
  test('wallet balance equals its ledger and rewards have fixed amounts',
      () async {
    final wallet = container.read(walletRepositoryProvider);
    await wallet.claimSimulatedReward();
    await wallet.claimDailyReward();
    expect(store.user.coins, 137);
    expect(
      store.transactions.fold<int>(0, (sum, tx) => sum + tx.coinsDelta),
      137,
    );
    expect(
      store.transactions.every(
        (tx) => tx.reference!.startsWith('demo:') && tx.bonusDelta == 0,
      ),
      isTrue,
    );
  });
  test('duplicate and concurrent unlock requests deduct exactly once',
      () async {
    final gateway = container.read(rewardGatewayProvider);
    await Future.wait(
      List.generate(20, (_) => gateway.unlockEpisode('lantern_e3')),
    );
    expect(store.user.coins, 90);
    expect(store.user.unlockedEpisodeIds, ['lantern_e3']);
    expect(
      store.transactions.where((tx) => tx.type == TxType.spend),
      hasLength(1),
    );
  });
  test('insufficient Coins do not partially change balance or entitlements',
      () async {
    final gateway = container.read(rewardGatewayProvider);
    for (final id in ['lantern_e3', 'lantern_e4', 'lantern_e5', 'clock_e3']) {
      await gateway.unlockEpisode(id);
    }
    final before = store.transactions.length;
    await expectLater(gateway.unlockEpisode('clock_e4'), throwsStateError);
    expect(store.user.coins, 0);
    expect(store.transactions, hasLength(before));
    expect(store.user.unlockedEpisodeIds.contains('clock_e4'), isFalse);
  });
  test('locked video cannot resolve before unlocking or with mismatched series',
      () async {
    final video = container.read(videoSourceProvider);
    final episode = store.episode('lantern_e3');
    expect(accessFor(episode, store.user), EpisodeAccessState.bonusRequired);
    await expectLater(
      video.playableUrl(
        seriesId: 'lantern',
        episodeId: episode.id,
        storagePath: episode.videoUrl,
      ),
      throwsStateError,
    );
    await container.read(rewardGatewayProvider).unlockEpisode(episode.id);
    expect(accessFor(episode, store.user), EpisodeAccessState.open);
    expect(
      await video.playableUrl(
        seriesId: 'lantern',
        episodeId: episode.id,
        storagePath: episode.videoUrl,
      ),
      startsWith('asset://'),
    );
    await expectLater(
      video.playableUrl(
        seriesId: 'clock',
        episodeId: episode.id,
        storagePath: episode.videoUrl,
      ),
      throwsStateError,
    );
  });
  test('free episode access does not deduct Coins', () async {
    await container.read(rewardGatewayProvider).unlockEpisode('lantern_e1');
    expect(store.user.coins, 120);
    expect(store.transactions, hasLength(1));
    expect(store.canPlay('lantern_e1'), isTrue);
  });
  test('daily claim is idempotent within cooldown and works on later days',
      () async {
    var instant = DateTime.utc(2026, 10, 8);
    final timedStore = DemoStore(clock: () => instant);
    final wallet = LocalDemoWalletRepository(timedStore);
    addTearDown(timedStore.dispose);
    await wallet.claimDailyReward();
    await expectLater(wallet.claimDailyReward(), throwsStateError);
    expect(timedStore.user.coins, 125);
    instant = instant.add(const Duration(hours: 20));
    await wallet.claimDailyReward();
    expect(timedStore.user.coins, 130);
    expect(
      timedStore.transactions.where((tx) => tx.type == TxType.dailyCheckIn),
      hasLength(2),
    );
  });
  test('favorites are idempotent and shared by profile and catalog services',
      () async {
    final favorites = container.read(favoritesRepositoryProvider);
    await favorites.setSaved('lantern', saved: true);
    await favorites.setSaved('lantern', saved: true);
    expect(store.user.favoriteSeriesIds, ['lantern']);
    await container
        .read(socialActionsGatewayProvider)
        .setSeriesSaved(seriesId: 'lantern', saved: false);
    expect(store.user.favoriteSeriesIds, isEmpty);
  });
  test('watch history replaces progress and rejects locked episode writes',
      () async {
    final progress = container.read(watchProgressRepositoryProvider);
    WatchProgress item(String id, int seconds) => WatchProgress(
          episodeId: id,
          position: Duration(seconds: seconds),
          duration: const Duration(seconds: 12),
          updatedAt: store.now,
        );
    await progress.record(item('lantern_e1', 2));
    await progress.record(item('lantern_e1', 5));
    expect(store.history.single.position.inSeconds, 5);
    await expectLater(progress.record(item('lantern_e3', 1)), throwsStateError);
  });
  test(
      'profile, balance, ledger and entitlement streams receive the same mutation',
      () async {
    final balances = <int>[];
    final subscription = container
        .read(walletRepositoryProvider)
        .watchBalance()
        .listen(balances.add);
    await Future<void>.delayed(Duration.zero);
    await container.read(rewardGatewayProvider).unlockEpisode('letters_e3');
    await Future<void>.delayed(Duration.zero);
    expect(balances, [120, 90]);
    expect(
      await container
          .read(episodeEntitlementRepositoryProvider)
          .watchUnlocked()
          .first,
      {'letters_e3'},
    );
    expect(
      (await container
              .read(transactionRepositoryProvider)
              .watchForUser('demo-guest')
              .first)
          .first
          .coinsDelta,
      -30,
    );
    await subscription.cancel();
  });
  test('accidental HTTP is blocked before a request can be created', () {
    HttpOverrides.runWithHttpOverrides(
      () {
        expect(HttpClient.new, throwsStateError);
      },
      OfflineHttpOverrides(),
    );
  });
  test('ad and subscription adapters never load a third-party SDK', () async {
    final ads = container.read(adGatewayProvider);
    await ads.initialize();
    expect(await ads.showRewarded(), 12);
    expect(await container.read(iapGatewayProvider).getOfferings(), isEmpty);
    expect(await container.read(iapGatewayProvider).purchase('vip'), isFalse);
    expect(container.read(authGatewayProvider), isA<LocalDemoAuthGateway>());
  });
}
