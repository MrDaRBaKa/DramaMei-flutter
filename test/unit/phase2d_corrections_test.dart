import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/data/demo/demo_state_store.dart';
import 'package:dramamei/data/demo/demo_promotional_reels.dart';
import 'package:dramamei/domain/interfaces/watch_progress_repository.dart';
import 'package:dramamei/features/episode_player/application/episode_access.dart';

void main() {
  test(
      'demo sequence rejects skipping without balance ledger or entitlement changes',
      () async {
    final store = DemoStore();
    addTearDown(store.dispose);
    expect(() => store.unlock('lantern_e5'), throwsStateError);
    expect(store.user.coins, 120);
    expect(store.transactions.length, 1);
    expect(store.user.unlockedEpisodeIds, isEmpty);
    expect(store.canPlay('lantern_e5'), false);
    store.unlock('lantern_e3');
    store.unlock('lantern_e4');
    store.unlock('lantern_e5');
    store.unlock('lantern_e5');
    expect(store.user.coins, 30);
    expect(store.transactions.length, 4);
  });
  test(
      'legacy ownership survives missing prerequisites but does not grant next access',
      () async {
    final store = DemoStore();
    addTearDown(store.dispose);
    store.user = store.user.copyWith(unlockedEpisodeIds: ['lantern_e4']);
    expect(store.canPlay('lantern_e4'), true);
    expect(store.canPlay('lantern_e5'), false);
    store.unlock('lantern_e4');
    expect(store.user.coins, 120);
  });
  test(
      'file persistence restores watched episode and position independent of purchases',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('dramamei-demo-resume-');
    addTearDown(() => directory.delete(recursive: true));
    final persistence = FileDemoStateStore(directory: directory);
    final first = DemoStore(persistence: persistence);
    first.record(
      WatchProgress(
        episodeId: 'lantern_e1',
        position: const Duration(seconds: 7),
        duration: const Duration(seconds: 12),
        updatedAt: DateTime.utc(2026, 10, 9),
      ),
    );
    first.unlock('lantern_e3');
    await first.dispose();
    final second = DemoStore(persistence: persistence);
    await second.restore();
    addTearDown(second.dispose);
    final resume =
        resumeFor(second.catalog.episodes, second.history, second.user)!;
    expect(resume.episodeId, 'lantern_e1');
    expect(resume.position.inSeconds, 7);
    expect(second.user.unlockedEpisodeIds, ['lantern_e3']);
    expect(second.user.coins, 90);
    expect(
      second.transactions.fold<int>(0, (sum, t) => sum + t.coinsDelta),
      90,
    );
    final openedButNotWatched = WatchProgress(
      episodeId: 'lantern_e3',
      position: Duration.zero,
      duration: const Duration(seconds: 12),
      updatedAt: DateTime.utc(2026, 10, 11),
    );
    expect(
        resumeFor(second.catalog.episodes,
                [openedButNotWatched, ...second.history], second.user,)!
            .episodeId,
        'lantern_e1',);
    final inaccessible = WatchProgress(
      episodeId: 'lantern_e5',
      position: const Duration(seconds: 2),
      duration: const Duration(seconds: 12),
      updatedAt: DateTime.utc(2026, 10, 10),
    );
    expect(
      resumeFor(
        second.catalog.episodes,
        [inaccessible, ...second.history],
        second.user,
      )!
          .episodeId,
      'lantern_e1',
    );
  });
  test(
      'promotional synthetic media uses separate catalog without wallet mutation',
      () async {
    final store = DemoStore();
    addTearDown(store.dispose);
    final promos = DemoPromotionalReels(store.catalog);
    final reels = await promos.list();
    expect(reels.length, 3);
    for (final reel in reels) {
      expect(await promos.playback(reel), 'asset://assets/demo/demo_test.mp4');
      expect(store.catalog.series.any((s) => s.id == reel.seriesId), true);
    }
    expect(store.transactions.length, 1);
    expect(store.user.coins, 120);
    expect(store.user.unlockedEpisodeIds, isEmpty);
    expect(store.history, isEmpty);
  });
}
