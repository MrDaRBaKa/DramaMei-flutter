import 'dart:io';

import 'independent_composition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'package:dramamei/features/episode_player/application/episode_player_notifier.dart';
import 'package:dramamei/main.dart' as app;

import 'phase2d_corrections_test.dart' show eventuallyNative;
import 'phase2d_visual_test.dart' show settleNative;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const api = String.fromEnvironment('APP_ENV') == 'local_api';
  testWidgets('confirmed resume survives a separate native app process',
      (tester) async {
    await app.main();
    await tester.pump();
    await eventuallyNative(
      tester,
      () => find.byType(DiscoverPage).evaluate().isNotEmpty,
    );
    final context = tester.element(find.byType(DiscoverPage));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    const series = api ? String.fromEnvironment('FIXTURE_SERIES') : 'lantern';
    const free = api ? String.fromEnvironment('FIXTURE_FREE') : 'lantern_e1';
    final history = api
        ? container.read(apiSessionProvider).history
        : (await tester.runAsync(() => container
            .read(watchProgressRepositoryProvider)
            .watchHistory()
            .first,))!;
    final saved = history.firstWhere((p) => p.episodeId == free);
    expect(saved.position.inSeconds, 7);
    expectIndependentComposition(tester);
    if (api) {
      final session = container.read(apiSessionProvider);
      expect(
        session.currentUser!.email,
        const String.fromEnvironment('FIXTURE_EMAIL'),
      );
      expect(session.user!.coins, 120);
      expect(session.user!.bonus, 30);
      expect(
        session.user!.unlockedEpisodeIds,
        contains(const String.fromEnvironment('FIXTURE_LOCKED')),
      );
      // No login or progress write is performed by this test.
    } else {
      expect(HttpClient.new, throwsStateError);
    }
    router.go('/series/$series');
    await settleNative(tester, 8);
    expect(find.byKey(const ValueKey('continue-position')), findsOneWidget);
    router.go('/player/$series/$free');
    await tester.pump();
    const args = EpisodePlayerArgs(seriesId: series, episodeId: free);
    if (api) {
      await eventuallyNative(
        tester,
        () => find.text('Media not configured').evaluate().isNotEmpty,
      );
      expect(
        container
            .read(episodePlayerNotifierProvider(args))
            .valueOrNull
            ?.controller,
        isNull,
      );
      expect(
        container.read(apiSessionProvider).history.single.position.inSeconds,
        7,
      );
    } else {
      await eventuallyNative(
        tester,
        () =>
            (container
                    .read(episodePlayerNotifierProvider(args))
                    .valueOrNull
                    ?.controller
                    ?.videoPlayerController
                    ?.value
                    .position
                    .inSeconds ??
                0) >=
            7,
      );
      final player = container
          .read(episodePlayerNotifierProvider(args))
          .requireValue
          .controller!;
      await tester.runAsync(() => player.pause());
      expect(
        player.videoPlayerController!.value.position.inSeconds,
        inInclusiveRange(7, 8),
      );
    }
    router.go('/series/$series');
    await settleNative(tester, 8);
    expect(tester.takeException(), isNull);
    debugPrint(
      'Separate native process restored confirmed progress; API 503 did not fabricate playback.',
    );
  });
}
