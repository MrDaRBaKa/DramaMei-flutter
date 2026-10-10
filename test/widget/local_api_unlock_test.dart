import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/features/episode_player/presentation/episode_player_page.dart';
import '../unit/data/api_integration_test.dart'
    show FixtureTransport, MemorySessionStore;

void main() {
  testWidgets('API auth gate selects login without changing preview default',
      (tester) async {
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: FixtureTransport(),
    );
    final router = buildRouter(
      requireAuth: true,
      isLoggedIn: () => false,
      loggedOutLocation: '/login',
      recordNavigation: false,
    );
    addTearDown(router.dispose);
    addTearDown(composition.session.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: composition.overrides,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    router.go('/onboarding');
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    router.go('/profile');
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });
  testWidgets(
      'refreshing an API unlock quote does not restart the player in a loop',
      (tester) async {
    final transport = FixtureTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    await tester.pumpWidget(
      ProviderScope(
        overrides: composition.overrides,
        child: const MaterialApp(
          home: EpisodePlayerPage(seriesId: '1', episodeId: '3'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Unlock episode'), findsOneWidget);
    final calls = transport.calls.length;
    await composition.session.refresh();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Unlock episode'), findsOneWidget);
    expect(transport.calls.length - calls, 6);
    expect(transport.calls.where((r) => r.endsWith('/playback')), isEmpty);
  });
  testWidgets('cold restored entitlement renders 503 without crashing',
      (tester) async {
    final transport = FixtureTransport()..owned = true;
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    await tester.pumpWidget(
      ProviderScope(
        overrides: composition.overrides,
        child: const MaterialApp(
          home: EpisodePlayerPage(seriesId: '1', episodeId: '3'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Media not configured'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
