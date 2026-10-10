import 'dart:io';

import 'package:better_player_plus/better_player_plus.dart';
import 'independent_composition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/domain/entities/transaction.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'package:dramamei/features/episode_player/application/episode_player_notifier.dart';
import 'package:dramamei/features/episode_player/presentation/episode_player_view.dart';
import 'package:dramamei/features/shorts/presentation/shorts_page.dart';
import 'package:dramamei/main.dart' as app;

Future<void> waitFor(WidgetTester tester, bool Function() ready) async {
  for (var attempt = 0; attempt < 100 && !ready(); attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  // A screen can appear while GoRouter still animates the outgoing route.
  await tester.pump(const Duration(milliseconds: 400));
  expect(ready(), isTrue, reason: 'Demo screen or native playback timed out.');
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline guest catalog, playback, unlock, rewards and favorites',
      (tester) async {
    await app.main();
    await tester.pump();
    await waitFor(
      tester,
      () => find.byType(DiscoverPage).evaluate().isNotEmpty,
    );
    final context = tester.element(find.byType(DiscoverPage));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final initialUser = (await tester.runAsync(
        () => container.read(userRepositoryProvider).byId('demo-guest'),))!;
    final initialLedger = (await tester.runAsync(() =>
        container.read(walletRepositoryProvider).watchTransactions().first,))!;
    var balance = initialUser.coins;
    expectIndependentComposition(tester);
    expect(HttpClient.new, throwsStateError);
    expect(
      (await container.read(currentSessionProvider.future))!.isGuest,
      isTrue,
    );
    expect(
      await container.read(seriesRepositoryProvider).forYou(),
      hasLength(3),
    );
    await waitFor(
      tester,
      () => find.text('The Last Lantern').evaluate().isNotEmpty,
    );
    debugPrint(
      'DEMO QA: cold start, guest, bundled catalog, HTTP isolation passed',
    );

    await tester.tap(find.text('The Last Lantern').first);
    await waitFor(
      tester,
      () =>
          find.text('Save').evaluate().isNotEmpty ||
          find.text('Saved').evaluate().isNotEmpty,
    );
    if (find.text('Save').evaluate().isNotEmpty) {
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
    }
    await waitFor(tester, () => find.text('Saved').evaluate().isNotEmpty);
    await tester.scrollUntilVisible(
      find.text('EP.1 - A Light in the Fog'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('EP.1 - A Light in the Fog'));
    const firstArgs =
        EpisodePlayerArgs(seriesId: 'lantern', episodeId: 'lantern_e1');
    await waitFor(
      tester,
      () =>
          container
              .read(episodePlayerNotifierProvider(firstArgs))
              .value
              ?.controller
              ?.videoPlayerController
              ?.value
              .initialized ==
          true,
    );
    final first = container
        .read(episodePlayerNotifierProvider(firstArgs))
        .requireValue
        .controller!;
    await waitFor(
      tester,
      () =>
          (first.videoPlayerController?.value.position.inMilliseconds ?? 0) >
          1500, // Allow the player's next whole-second history event to arrive.
    );
    await tester.runAsync(() => first.pause());
    await tester.pump(const Duration(milliseconds: 400));
    expect(first.isPlaying(), isFalse);
    await tester.runAsync(() => first.play());
    await tester.pump(const Duration(milliseconds: 400));
    expect(first.isPlaying(), isTrue);
    debugPrint(
      'DEMO QA: series detail, save, local H264 playback, pause and resume passed',
    );

    await tester.runAsync(() => first.pause());
    if (find.byTooltip('Next').evaluate().isEmpty) {
      await tester.tapAt(
        tester.getTopLeft(find.byType(EpisodePlayerView)) +
            const Offset(30, 200),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.tap(find.byTooltip('Next'));
    await waitFor(
      tester,
      () => find.textContaining('The Moving Map').evaluate().isNotEmpty,
    );
    await tester.tap(find.byTooltip('Next'));
    await waitFor(
      tester,
      () =>
          initialUser.unlockedEpisodeIds.contains('lantern_e3') ||
          find.text('Unlock episode').evaluate().isNotEmpty,
    );
    const lockedArgs =
        EpisodePlayerArgs(seriesId: 'lantern', episodeId: 'lantern_e3');
    if (!initialUser.unlockedEpisodeIds.contains('lantern_e3')) {
      expect(
        container
            .read(episodePlayerNotifierProvider(lockedArgs))
            .requireValue
            .controller,
        isNull,
      );
      expect(
        (await container.read(userRepositoryProvider).byId('demo-guest')).coins,
        balance,
      );
      await tester.tap(find.text('Unlock episode'));
      balance -= 30;
    }
    await waitFor(
      tester,
      () =>
          container
              .read(episodePlayerNotifierProvider(lockedArgs))
              .value
              ?.controller
              ?.videoPlayerController
              ?.value
              .initialized ==
          true,
    );
    await container.read(rewardGatewayProvider).unlockEpisode('lantern_e3');
    expect(
      (await container.read(userRepositoryProvider).byId('demo-guest')).coins,
      balance,
    );
    debugPrint(
      'DEMO QA: episode navigation, locked media, unlock and duplicate deduction passed',
    );

    router.go('/rewards');
    await waitFor(
      tester,
      () => find.text('Demo Coins: $balance').evaluate().isNotEmpty,
    );
    await tester.scrollUntilVisible(
      find.text('Simulate'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Simulate'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Simulate'));
    balance += 12;
    await tester.pump(const Duration(milliseconds: 400));
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await waitFor(
      tester,
      () => find.text('Demo Coins: $balance').evaluate().isNotEmpty,
    );
    await tester.ensureVisible(find.text('Claim'));
    await tester.pump(const Duration(milliseconds: 400));
    final claim =
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Claim'));
    if (claim.onPressed != null) {
      await tester.tap(find.text('Claim'));
      balance += 5;
    }
    await waitFor(
      tester,
      () => find.text('Demo Coins: $balance').evaluate().isNotEmpty,
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Claim'))
          .onPressed,
      isNull,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Demo Coins: $balance'), findsOneWidget);

    await tester.tap(find.text('My List').last);
    await waitFor(
      tester,
      () => find.text('The Last Lantern').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('Profile').last);
    await waitFor(tester, () => find.text('Demo Guest').evaluate().isNotEmpty);
    final ledger = (await tester.runAsync(() =>
        container.read(walletRepositoryProvider).watchTransactions().first,))!;
    expect(
      ledger.where((tx) => tx.type == TxType.spend),
      hasLength(
        initialLedger.where((tx) => tx.type == TxType.spend).length +
            (initialUser.unlockedEpisodeIds.contains('lantern_e3') ? 0 : 1),
      ),
    );
    expect(ledger.fold<int>(0, (sum, tx) => sum + tx.coinsDelta), balance);
    final history = (await tester.runAsync(() =>
        container.read(watchProgressRepositoryProvider).watchHistory().first,))!;
    expect(
      history.any(
        (row) =>
            row.episodeId == 'lantern_e1' && row.position.inMilliseconds > 0,
      ),
      isTrue,
    );
    debugPrint(
      'DEMO QA: simulated rewards, cooldown, favorites, guest profile, ledger and watch history passed',
    );

    await tester.tap(find.text('Shorts').last);
    await waitFor(tester, () => find.byType(ShortsPage).evaluate().isNotEmpty);
    expect(find.text('Unlock episode'), findsNothing);
    expect(
      find.byKey(const ValueKey('trailer-watch-series')).hitTestable(),
      findsOneWidget,
    );
    await waitFor(
      tester,
      () => find.byType(BetterPlayer).evaluate().isNotEmpty,
    );
    final shorts =
        tester.widget<BetterPlayer>(find.byType(BetterPlayer)).controller;
    await waitFor(
      tester,
      () =>
          (shorts.videoPlayerController?.value.position.inMilliseconds ?? 0) >
          500,
    );
    expect(
      (await container.read(userRepositoryProvider).byId('demo-guest')).coins,
      balance,
    );
    expect(tester.takeException(), isNull);
    router.go('/subscribe');
    await waitFor(
      tester,
      () => find
          .textContaining('Subscriptions and purchases are disabled')
          .evaluate()
          .isNotEmpty,
    );
    expectIndependentComposition(tester);
    debugPrint(
      'DEMO QA: free promotional playback without wallet mutation and disabled subscriptions passed',
    );
    router.go('/discover');
    await tester.pump(const Duration(milliseconds: 500));
  });
}
