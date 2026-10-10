import 'dart:io';
import 'independent_composition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/main.dart' as app;
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'phase2d_capture.dart';

Future<void> settleBranding(WidgetTester tester, [int count = 12]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const api = String.fromEnvironment('APP_ENV') == 'local_api';
  testWidgets(
      'DramaMei Pixel 8 branding preserves session and wallet in both languages and themes',
      (tester) async {
    await app.main();
    await tester.pump();
    for (var i = 0;
        i < 100 &&
            find.byType(DiscoverPage).evaluate().isEmpty &&
            find.byType(LoginPage).evaluate().isEmpty;
        i++) {
      await settleBranding(tester, 1);
    }
    if (find.byType(LoginPage).evaluate().isNotEmpty) {
      expect(api, isTrue);
      final container =
          ProviderScope.containerOf(tester.element(find.byType(LoginPage)));
      await tester.runAsync(
        () => container.read(apiSessionProvider).signInWithEmail(
              const String.fromEnvironment('FIXTURE_EMAIL'),
              const String.fromEnvironment('FIXTURE_PASSWORD'),
            ),
      );
      await settleBranding(tester);
    }
    expect(find.byType(DiscoverPage), findsOneWidget);
    expectIndependentComposition(tester);
    if (!api) expect(HttpClient.new, throwsStateError);
    final context = tester.element(find.byType(DiscoverPage));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final preferences = container.read(uiPreferencesProvider.notifier);
    await tester.runAsync(() => preferences.ready);
    final initialAppearance = container.read(uiPreferencesProvider);
    addTearDown(() => preferences.select(
        language: initialAppearance.language,
        theme: initialAppearance.theme,
        deviceLanguage: initialAppearance.language == null,),);
    final initialSession =
        (await container.read(currentSessionProvider.future))!;
    if (api) {
      expect(
        container.read(apiSessionProvider).currentUser!.email,
        const String.fromEnvironment('FIXTURE_EMAIL'),
        reason: 'Do not use another viewer session.',
      );
    }
    final wallet = container.read(walletRepositoryProvider);
    final initialWallet =
        await tester.runAsync(() => wallet.watchBalance().first);
    for (final variant in ['en-dark', 'ar-dark', 'en-light', 'ar-light']) {
      final parts = variant.split('-');
      router.go('/settings');
      await settleBranding(tester);
      await tester.tap(find.byKey(ValueKey('language-${parts.first}')));
      await settleBranding(tester, 4);
      await tester.ensureVisible(find.byKey(ValueKey('theme-${parts.last}')));
      await tester.tap(find.byKey(ValueKey('theme-${parts.last}')));
      await settleBranding(tester, 4);
      for (final route in {
        'home': '/discover',
        'settings': '/settings',
        'wallet': '/wallet',
        'about': '/about',
        'rewards': '/rewards',
      }.entries) {
        router.go(route.value);
        await settleBranding(tester);
        final scaffold = tester.element(find.byType(Scaffold).last);
        expect(
          Directionality.of(scaffold),
          parts.first == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(
          Theme.of(scaffold).brightness,
          parts.last == 'dark' ? Brightness.dark : Brightness.light,
        );
        final material = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(
          material.onGenerateTitle!(scaffold),
          parts.first == 'ar' ? 'دراما مي' : 'DramaMei',
        );
        expect(
          (await container.read(currentSessionProvider.future))!.uid,
          initialSession.uid,
        );
        if (route.key == 'home') {
          expect(
            find.text(parts.first == 'ar' ? 'دراما مي' : 'DramaMei'),
            findsOneWidget,
          );
        }
        if (route.key == 'about') {
          expect(find.textContaining('Mahmoud Fouda'), findsNothing);
          expect(find.textContaining('mahmoud0019@gmail.com'), findsNothing);
        }
        await nativeScreenshot(
          tester,
          '${api ? 'api' : 'demo'}/$variant-${route.key}',
        );
      }
    }
    router.go('/settings');
    await settleBranding(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('theme-system')));
    await tester.tap(find.byKey(const ValueKey('theme-system')));
    await settleBranding(tester);
    expect(container.read(uiPreferencesProvider).theme, ThemeMode.system);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness,
      tester.platformDispatcher.platformBrightness,
    );
    final finalWallet =
        await tester.runAsync(() => wallet.watchBalance().first);
    expect(finalWallet, initialWallet);
    if (api) {
      final session = container.read(apiSessionProvider);
      final initialUser = session.user!;
      final initialHistory = session.history
          .map((p) => '${p.episodeId}:${p.position.inSeconds}')
          .toList();
      await tester.runAsync(() async {
        const free = String.fromEnvironment('FIXTURE_FREE');
        final episodes = await session.episodes
            .bySeriesId(const String.fromEnvironment('FIXTURE_SERIES'));
        final locked = episodes.firstWhere(
          (e) =>
              e.bonusUnlockCost != null &&
              !initialUser.unlockedEpisodeIds.contains(e.id),
        );
        await expectLater(
          session.api.request(
            'POST',
            'episodes/${locked.id}/playback',
            authenticated: true,
          ),
          throwsA(
            isA<ApiFailure>().having(
              (e) => e.code,
              'code',
              anyOf('EPISODE_LOCKED', 'EPISODE_PREREQUISITE_REQUIRED'),
            ),
          ),
        );
        await expectLater(
          session.api
              .request('POST', 'episodes/$free/playback', authenticated: true),
          throwsA(
            isA<ApiFailure>()
                .having((e) => e.code, 'code', 'MEDIA_NOT_CONFIGURED')
                .having((e) => e.status, 'status', 503),
          ),
        );
        await session.refresh();
      });
      expect(session.user, initialUser);
      expect(
        session.history
            .map((p) => '${p.episodeId}:${p.position.inSeconds}')
            .toList(),
        initialHistory,
      );
    }
    expectIndependentComposition(tester);
    await tester.runAsync(
      () => preferences.select(language: 'en', theme: ThemeMode.dark),
    );
    router.go('/discover');
    await settleBranding(tester);
  });
}
