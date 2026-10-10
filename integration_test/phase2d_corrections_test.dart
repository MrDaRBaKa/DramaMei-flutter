import 'dart:io';
import 'package:better_player_plus/better_player_plus.dart';
import 'independent_composition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/main.dart' as app;
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/core/l10n/app_strings.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/domain/interfaces/watch_progress_repository.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/features/episode_player/application/episode_player_notifier.dart';
import 'package:dramamei/features/episode_player/presentation/episode_player_view.dart';
import 'package:dramamei/shared/widgets/app_bottom_nav.dart';
import 'phase2d_capture.dart';
import 'phase2d_visual_test.dart' show settleNative;

/// Delegates every request to actual HTTP. Records paths/status only, no secrets.
class ActualApiTrace implements ApiTransport {
  final _actual = IoApiTransport();
  final paths = <String>[];
  final results = <String>[];
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    paths.add('$method ${uri.path}');
    final result =
        await _actual.send(uri, method, headers, body, timeout, cancellation);
    results.add('$method ${uri.path} ${result.status}');
    return result;
  }

  @override
  void close() => _actual.close();
}

Future<void> eventuallyNative(
  WidgetTester tester,
  bool Function() ready,
) async {
  for (var i = 0; i < 100 && !ready(); i++) {
    await settleNative(tester, 1);
  }
  expect(ready(), true, reason: 'Actual native workflow timed out.');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const api = String.fromEnvironment('APP_ENV') == 'local_api';
  testWidgets('Pixel 8 critical corrections on actual local services',
      (tester) async {
    final trace = api ? ActualApiTrace() : null;
    await app.main(localApiTransport: trace);
    await tester.pump();
    await eventuallyNative(
      tester,
      () =>
          find.byType(DiscoverPage).evaluate().isNotEmpty ||
          find.byType(LoginPage).evaluate().isNotEmpty,
    );
    final context = tester.element(
      find.byType(DiscoverPage).evaluate().isNotEmpty
          ? find.byType(DiscoverPage)
          : find.byType(LoginPage),
    );
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    if (api &&
        container.read(apiSessionProvider).currentUser?.email !=
            const String.fromEnvironment('FIXTURE_EMAIL')) {
      await tester.runAsync(
        () => container.read(apiSessionProvider).signInWithEmail(
              const String.fromEnvironment('FIXTURE_EMAIL'),
              const String.fromEnvironment('FIXTURE_PASSWORD'),
            ),
      );
      await settleNative(tester);
    }
    expectIndependentComposition(tester);
    if (!api) expect(HttpClient.new, throwsStateError);
    const series = api ? String.fromEnvironment('FIXTURE_SERIES') : 'lantern';
    const free = api ? String.fromEnvironment('FIXTURE_FREE') : 'lantern_e1';
    const locked =
        api ? String.fromEnvironment('FIXTURE_LOCKED') : 'lantern_e3';
    const later =
        api ? String.fromEnvironment('FIXTURE_UNOWNED') : 'lantern_e5';
    final preferences = container.read(uiPreferencesProvider.notifier);
    // API startup has already restored the actual authoritative snapshot.
    // Awaiting a lazily created StreamProvider inside the test's fake clock
    // would prevent the pump needed to deliver its initial event.
    final initial = api
        ? container.read(apiSessionProvider).user
        : await container.read(currentAppUserDocProvider.future);
    final initialTx = api
        ? container.read(apiSessionProvider).history
        : await container
            .read(watchProgressRepositoryProvider)
            .watchHistory()
            .first;
    debugPrint(
        'CRITICAL CORRECTIONS: local snapshot restored; begin native workflows.',);
    if (api) {
      expect(initial!.coins, 120);
      expect(initial.bonus, 60);
      expect(initial.unlockedEpisodeIds, isEmpty);
      expect(initialTx, isEmpty);
    }
    BetterPlayerController? player;
    Future<void> route(String path) async {
      router.go(path);
      await settleNative(tester, 24);
    }

    Future<void> photo(String variant, String screen) => nativeScreenshot(
          tester,
          '${api ? 'corrections-api' : 'corrections-demo'}/$variant-$screen',
        );
    for (final variant in ['en-dark', 'ar-dark', 'en-light', 'ar-light'].where(
        (v) =>
            const String.fromEnvironment('CAPTURE_VARIANT').isEmpty ||
            v == const String.fromEnvironment('CAPTURE_VARIANT'),)) {
      final parts = variant.split('-');
      await route('/settings');
      await tester.runAsync(
        () => preferences.select(
          language: parts[0],
          theme: parts[1] == 'dark' ? ThemeMode.dark : ThemeMode.light,
        ),
      );
      await route('/player/$series/$later');
      expect(find.byType(AppBottomNav), findsNothing);
      expect(
        find
            .text(AppStrings(Locale(parts[0])).text('Go to prerequisite'))
            .hitTestable(),
        findsOneWidget,
      );
      if (api) {
        await tester.tap(
          find
              .text(AppStrings(Locale(parts[0])).text('Unlock episode'))
              .hitTestable(),
        );
        await settleNative(tester, 4);
        await tester.tap(
          find.text(AppStrings(Locale(parts[0])).text('Confirm')).hitTestable(),
        );
        await settleNative(tester, 24);
        expect(
          find.text(
            AppStrings(Locale(parts[0]))
                .text('Unlock earlier paid episodes in this series first.'),
          ),
          findsOneWidget,
        );
        expect(container.read(apiSessionProvider).user!.coins, 120);
        expect(container.read(apiSessionProvider).user!.bonus, 60);
        expect(
          trace!.results
              .lastWhere((p) => p.contains('/unlock'))
              .endsWith(' 409'),
          true,
        );
      }
      await photo(variant, 'sequence-rejected');
      await route('/player/$series/$locked');
      await photo(variant, 'locked-player');
      await tester.tap(find.byKey(const ValueKey('player-episodes')));
      await settleNative(tester, 4);
      await photo(variant, 'episode-selector');
      router.pop();
      await settleNative(tester, 4);
      await route('/player/$series/$free');
      if (!api) {
        const args =
            EpisodePlayerArgs(seriesId: 'lantern', episodeId: 'lantern_e1');
        await eventuallyNative(
          tester,
          () =>
              container
                  .read(episodePlayerNotifierProvider(args))
                  .valueOrNull
                  ?.controller
                  ?.isVideoInitialized() ==
              true,
        );
        player = container
            .read(episodePlayerNotifierProvider(args))
            .requireValue
            .controller!;
        // The persistent demo may resume near the end of this 12-second clip.
        // Start the control timing exercise at zero; resume has separate checks.
        await tester.runAsync(() => player!.seekTo(Duration.zero));
        await tester.runAsync(() => player!.play());
        await settleNative(tester, 20);
        expect(
          find.byKey(const ValueKey('player-episodes')),
          findsNothing,
          reason: 'Controls auto-hide during actual playback.',
        );
        await photo(variant, 'fullscreen-hidden-controls');
        await tester.runAsync(() => player!.pause());
        await settleNative(tester, 2);
        await tester.tapAt(
          tester.getTopLeft(find.byType(EpisodePlayerView)) +
              Offset(
                tester.getSize(find.byType(EpisodePlayerView)).width * .2,
                tester.getSize(find.byType(EpisodePlayerView)).height * .35,
              ),
        );
        await settleNative(tester, 2);
        expect(find.byKey(const ValueKey('player-episodes')), findsNothing);
        await tester.tapAt(
          tester.getTopLeft(find.byType(EpisodePlayerView)) +
              Offset(
                tester.getSize(find.byType(EpisodePlayerView)).width * .2,
                tester.getSize(find.byType(EpisodePlayerView)).height * .35,
              ),
        );
        await settleNative(tester, 2);
        await tester.runAsync(() => player!.seekTo(Duration.zero));
        await tester.runAsync(() => player!.play());
        await settleNative(tester, 2);
        await tester.tap(find.byKey(const ValueKey('player-play-pause')));
        await settleNative(tester, 4);
        expect(player.isPlaying(), false);
        final viewport =
            tester.element(find.byKey(const ValueKey('immersive-player')));
        expect(
          tester.getSize(find.byKey(const ValueKey('immersive-player'))),
          MediaQuery.sizeOf(viewport),
        );
        await photo(variant, 'fullscreen-player');
        await tester.tap(find.byKey(const ValueKey('player-fit')));
        await settleNative(tester, 4);
        await photo(variant, 'fullscreen-fit');
        await tester.runAsync(() => player!.seekTo(const Duration(seconds: 7)));
        await settleNative(tester, 8);
      } else {
        expect(find.byType(BetterPlayer), findsNothing);
        expect(
          find.text(
            AppStrings(Locale(parts[0])).text('Media not configured'),
          ),
          findsOneWidget,
        );
        await photo(variant, 'media-unconfigured');
      }
      final beforePromo =
          container.read(currentAppUserDocProvider).valueOrNull!;
      final callStart = trace?.paths.length ?? 0;
      await route('/shorts');
      expect(
        find.text(AppStrings(Locale(parts[0])).text('Unlock episode')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('trailer-watch-series')).hitTestable(),
        findsOneWidget,
      );
      await photo(variant, 'free-promotional-reels');
      if (api) {
        final calls = trace!.paths.skip(callStart).toList();
        expect(
          calls.where(
            (p) =>
                p.contains('wallet') ||
                p.contains('unlock') ||
                p.contains('entitlements'),
          ),
          isEmpty,
        );
        expect(calls.any((p) => p.contains('promotional-reels')), true);
      }
      expect(
        container.read(currentAppUserDocProvider).valueOrNull!.coins,
        beforePromo.coins,
      );
      expect(
        container
            .read(currentAppUserDocProvider)
            .valueOrNull!
            .unlockedEpisodeIds,
        beforePromo.unlockedEpisodeIds,
      );
      await tester.tap(
        find.byKey(const ValueKey('trailer-watch-series')).hitTestable(),
      );
      await settleNative(tester);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/series/$series',
      );
      await photo(variant, 'trailer-to-series');
      if (api) {
        // Explicit fictional historical fixture, never an automatic playback event.
        await tester.runAsync(
          () => container.read(apiSessionProvider).recordProgress(
                WatchProgress(
                  episodeId: free,
                  position: const Duration(seconds: 7),
                  duration: const Duration(seconds: 12),
                  updatedAt: DateTime.now().toUtc(),
                ),
              ),
        );
      }
      await route('/series/$series');
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -260),
      );
      await settleNative(tester, 4);
      expect(
        find.byKey(const ValueKey('continue-position')).hitTestable(),
        findsOneWidget,
      );
      await photo(variant, 'continue-watching');
    }
    if (api) {
      await tester.runAsync(
        () => preferences.select(language: 'en', theme: ThemeMode.dark),
      );
      await route('/player/$series/$locked');
      await tester.tap(find.text('Unlock episode').hitTestable());
      await settleNative(tester, 4);
      await tester.tap(find.text('Confirm'));
      await settleNative(tester, 24);
      final session = container.read(apiSessionProvider);
      expect(session.user!.bonus, 30);
      expect(session.user!.coins, 120);
      await tester.runAsync(() => session.unlock(locked));
      expect(session.user!.bonus, 30);
      expect(session.user!.unlockedEpisodeIds, [locked]);
      expect(
        session.transactions.where((t) => t.type.name == 'spend').length,
        1,
      );
      expect(session.history.single.episodeId, free);
      expect(session.history.single.position.inSeconds, 7);
      final before = session.history.single.position;
      await route('/player/$series/$free');
      await settleNative(tester, 16);
      expect(
        session.history.single.position,
        before,
        reason: '503 never fabricates progress.',
      );
      // New session object reads Android Keystore and reloads actual server history.
      final restored = LocalApiComposition(ApiConfig.fromDefines());
      await tester.runAsync(() => restored.session.restore());
      expect(restored.session.history.single.position.inSeconds, 7);
      expect(restored.session.history.single.episodeId, free);
      expect(restored.session.user!.unlockedEpisodeIds, [locked]);
      restored.session.dispose();
    }
    await tester.runAsync(
      () => preferences.select(language: 'en', theme: ThemeMode.dark),
    );
    await route('/series/$series');
    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(tester.takeException(), isNull);
    debugPrint(
      'CRITICAL CORRECTIONS: real ${api ? 'Laravel/MariaDB API' : 'offline synthetic native playback'} workflow passed; four locale/theme variants verified.',
    );
  });
}
