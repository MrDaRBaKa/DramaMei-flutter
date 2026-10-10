// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/env/env.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/features/episode_player/application/episode_player_notifier.dart';
import 'package:dramamei/features/episode_player/presentation/immersive_player_scope.dart';
import 'package:dramamei/shared/widgets/app_bottom_nav.dart';

class _MemoryAppearance implements UiPreferenceStore {
  @override
  Future<Map<String, dynamic>?> read() async => null;
  @override
  Future<void> write(Map<String, dynamic> value) async {}
}

Future<void> _nativeFrames(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Bundled video plays after cache retirement without user writes',
      (tester) async {
    env = Env.fromDefines();
    final previousHttp = HttpOverrides.current;
    HttpOverrides.global = OfflineHttpOverrides();
    final store = DemoStore(); // Deliberately no file-backed persistence.
    final router = buildRouter(requireAuth: false, recordNavigation: false);
    final container = ProviderContainer(overrides: [
      ...localDemoOverrides(store),
      uiPreferenceStoreProvider.overrideWithValue(_MemoryAppearance()),
    ],);
    try {
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),);
      await _nativeFrames(tester, 35);
      router.go('/player/lantern/lantern_e1');
      const args =
          EpisodePlayerArgs(seriesId: 'lantern', episodeId: 'lantern_e1');
      for (var i = 0; i < 100; i++) {
        await _nativeFrames(tester, 1);
        if (container
                .read(episodePlayerNotifierProvider(args))
                .valueOrNull
                ?.controller
                ?.isVideoInitialized() ==
            true) {
          break;
        }
      }
      final player = container
          .read(episodePlayerNotifierProvider(args))
          .requireValue
          .controller!;
      expect(player.isVideoInitialized(), isTrue);
      expect(player.videoPlayerController!.value.size!.width, greaterThan(0));
      expect(find.byType(AppBottomNav), findsNothing);
      await tester.runAsync(() => PlayerSystemUi.settled);
      await tester.runAsync(() => player.seekTo(Duration.zero));
      await tester.runAsync(() => player.play());
      await _nativeFrames(tester, 25);
      expect(player.videoPlayerController!.value.position.inMilliseconds,
          greaterThan(500),);
      await tester.runAsync(() => player.pause());
      router.go('/discover');
      await _nativeFrames(tester, 15);
      await tester.runAsync(() => PlayerSystemUi.settled);
      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(store.user.coins, 120);
      expect(store.transactions, hasLength(1));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await _nativeFrames(tester, 2);
      container.dispose();
      router.dispose();
      await store.dispose();
      HttpOverrides.global = previousHttp;
    }
  });
}
