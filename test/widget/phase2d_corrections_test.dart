import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/features/episode_player/presentation/immersive_player_scope.dart';
import 'package:dramamei/shared/widgets/app_bottom_nav.dart';
import '../unit/core/ui_preferences_test.dart' show MemoryPreferences;
import '../unit/data/api_integration_test.dart'
    show FixtureTransport, MemorySessionStore;

class PromoTransport extends FixtureTransport {
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    if (!uri.path.contains('promotional-reels')) {
      return super.send(uri, method, headers, body, timeout, cancellation);
    }
    calls.add('$method ${uri.path}');
    expect(headers.containsKey('Authorization'), false);
    return uri.path.endsWith('/playback')
        ? ApiResponse(
            503,
            jsonEncode({
              'error': {'code': 'MEDIA_NOT_CONFIGURED'},
            }),
          )
        : ApiResponse(
            200,
            jsonEncode({
              'data': [
                {
                  'id': 1,
                  'series_id': 1,
                  'title': 'Fictional trailer',
                  'description': 'Free preview',
                  'cover_path': null,
                  'is_free': true,
                }
              ],
              'meta': {'page': 1, 'last_page': 1},
            }),
          );
  }
}

void main() {
  testWidgets('immersive leases restore bars only after the last player leaves',
      (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(PlayerSystemUi.channel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(PlayerSystemUi.channel, null),
    );
    await tester.pumpWidget(
      const MaterialApp(home: ImmersivePlayerScope(child: SizedBox())),
    );
    await tester.pump();
    await tester.runAsync(() => PlayerSystemUi.settled);
    expect(calls.last, 'enter');
    PlayerSystemUi.enter();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.runAsync(() => PlayerSystemUi.settled);
    expect(calls.where((c) => c == 'exit'), isEmpty);
    PlayerSystemUi.exit();
    await tester.pump();
    await tester.runAsync(() => PlayerSystemUi.settled);
    expect(calls.last, 'exit');
  });
  for (final language in ['ar', 'en']) {
    for (final theme in ['dark', 'light']) {
      testWidgets('fullscreen locked layout and selector $language $theme',
          (tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          PlayerSystemUi.channel,
          (call) async => null,
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockMethodCallHandler(PlayerSystemUi.channel, null),
        );
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = DemoStore();
        final preferences = MemoryPreferences()
          ..value = {'language': language, 'theme': theme};
        final container = ProviderContainer(
          overrides: [
            ...localDemoOverrides(store),
            uiPreferenceStoreProvider.overrideWithValue(preferences),
          ],
        );
        await container.read(uiPreferencesProvider.notifier).ready;
        final router = buildRouter(recordNavigation: false)
          ..go('/player/lantern/lantern_e5');
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: DramaMeiApp(router: router),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomNav), findsNothing);
        expect(
          tester.getSize(find.byKey(const ValueKey('immersive-player'))),
          const Size(360, 800),
        );
        expect(
          Directionality.of(
            tester.element(find.byKey(const ValueKey('immersive-player'))),
          ),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await tester.tap(find.byKey(const ValueKey('player-episodes')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('select-episode-5')), findsOneWidget);
        expect(tester.takeException(), isNull);
        router.go('/discover');
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomNav), findsOneWidget);
        final normal = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,);
        expect(normal.value.statusBarIconBrightness,
            theme == 'dark' ? Brightness.light : Brightness.dark,);
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        container.dispose();
        await store.dispose();
        await tester.pump();
        await tester.runAsync(() => PlayerSystemUi.settled);
      });
    }
  }
  testWidgets(
      'API trailer playback makes no wallet or entitlement requests and links to series',
      (tester) async {
    final transport = PromoTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    final router = buildRouter(recordNavigation: false)..go('/shorts');
    final container = ProviderContainer(
      overrides: [
        ...composition.overrides,
        uiPreferenceStoreProvider.overrideWithValue(MemoryPreferences()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(transport.calls, [
      'GET /api/v1/promotional-reels',
      'POST /api/v1/promotional-reels/1/playback',
    ]);
    expect(find.text('Media not configured'), findsOneWidget);
    expect(find.text('Unlock episode'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('trailer-watch-series')));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      '/series/1',
    );
    expect(
      transport.calls.any(
        (c) =>
            c.contains('wallet') ||
            c.contains('unlock') ||
            c.contains('entitlements'),
      ),
      false,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    container.dispose();
    composition.session.dispose();
  });
}
