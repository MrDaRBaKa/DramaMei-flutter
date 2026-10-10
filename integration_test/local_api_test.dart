import 'independent_composition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/domain/interfaces/watch_progress_repository.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/features/auth/application/auth_notifier.dart';
import 'package:dramamei/features/discover/presentation/api_catalog_view.dart';
import 'package:dramamei/features/discover/application/api_catalog_notifier.dart';
import 'package:dramamei/features/episode_player/application/episode_player_notifier.dart';
import 'package:dramamei/main.dart' as app;

Future<void> apiWait(WidgetTester tester, bool Function() ready) async {
  var stable = 0;
  for (var attempt = 0; attempt < 150 && stable < 3; attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    stable = ready() ? stable + 1 : 0;
  }
  expect(ready(), isTrue, reason: 'Local API screen timed out.');
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const email = String.fromEnvironment('FIXTURE_EMAIL');
  const password = String.fromEnvironment('FIXTURE_PASSWORD');
  const seriesId = String.fromEnvironment('FIXTURE_SERIES');
  const title = String.fromEnvironment('FIXTURE_TITLE');
  const free = String.fromEnvironment('FIXTURE_FREE');
  const locked = String.fromEnvironment('FIXTURE_LOCKED');
  const unowned = String.fromEnvironment('FIXTURE_UNOWNED');
  const expensive = String.fromEnvironment('FIXTURE_EXPENSIVE');
  testWidgets(
      'actual admin catalog, login, wallet, unlock and protected media on Pixel_8',
      (tester) async {
    expect(
      email,
      isNotEmpty,
      reason: 'Prepare a local fixture and pass its ignored defines file.',
    );
    final previous = LocalApiComposition(ApiConfig.fromDefines());
    await tester.runAsync(() async {
      await previous.session.restore();
      if (previous.session.currentUser != null) {
        expect(
          previous.session.currentUser!.email,
          isIn([email, const String.fromEnvironment('FIXTURE_PREVIOUS_EMAIL')]),
          reason: 'Do not replace another local user session.',
        );
        await previous.session.signOut();
      }
    });
    previous.session.dispose();
    await app.main();
    await tester.pump();
    await apiWait(tester, () => find.byType(LoginPage).evaluate().isNotEmpty);
    final loginContainer =
        ProviderScope.containerOf(tester.element(find.byType(LoginPage)));
    await tester.enterText(find.byType(TextField).at(0), email);
    await tester.enterText(find.byType(TextField).at(1), password);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    for (var attempt = 0;
        attempt < 60 && find.byType(LoginPage).evaluate().isNotEmpty;
        attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
    }
    if (find.byType(LoginPage).evaluate().isNotEmpty) {
      debugPrint(
        'API login failure: ${loginContainer.read(authNotifierProvider).valueOrNull?.error ?? 'request pending'}',
      );
    }
    final catalogState = loginContainer.read(apiCatalogNotifierProvider);
    debugPrint(
      'Catalog status: ${catalogState.isLoading ? 'loading' : catalogState.hasError ? 'error ${catalogState.error.runtimeType}: ${catalogState.error}' : 'loaded ${catalogState.valueOrNull?.page.items.length} rows'}; catalog widgets ${find.byType(ApiCatalogView).evaluate().length}',
    );
    await apiWait(
      tester,
      () =>
          find.byType(ApiCatalogView).evaluate().isNotEmpty &&
          (loginContainer
                  .read(apiCatalogNotifierProvider)
                  .valueOrNull
                  ?.page
                  .items
                  .any((s) => s.title == title) ??
              false),
    );
    final context = tester.element(find.byType(ApiCatalogView));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final session = container.read(apiSessionProvider);
    expectIndependentComposition(tester);
    expect(session.user!.coins, 120);
    expect(session.user!.bonus, 60);
    expect(session.user!.unlockedEpisodeIds, isEmpty);
    await tester.tap(find.byTooltip('Refresh catalog'));
    await apiWait(
      tester,
      () =>
          container
              .read(apiCatalogNotifierProvider)
              .valueOrNull
              ?.page
              .items
              .any((s) => s.title == title) ??
          false,
    );
    await apiWait(
      tester,
      () =>
          find.byType(CustomScrollView).evaluate().isNotEmpty &&
          !container.read(apiCatalogNotifierProvider).isLoading,
    );
    await tester.scrollUntilVisible(
      find.text(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(title).first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(title).first);
    await apiWait(
      tester,
      () =>
          find.text('Save').evaluate().isNotEmpty ||
          find.text('Saved').evaluate().isNotEmpty,
    );
    if (find.text('Saved').evaluate().isNotEmpty) {
      await tester.ensureVisible(find.text('Saved'));
      await tester.tap(find.text('Saved'));
      await apiWait(tester, () => find.text('Save').evaluate().isNotEmpty);
    }
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await apiWait(tester, () => find.text('Saved').evaluate().isNotEmpty);
    expect(session.user!.favoriteSeriesIds, contains(seriesId));
    await tester.scrollUntilVisible(
      find.text('EP.2 - Integration Episode 2'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('EP.2 - Integration Episode 2'));
    await apiWait(
      tester,
      () => find
          .widgetWithText(FilledButton, 'Unlock episode')
          .evaluate()
          .isNotEmpty,
    );
    const args = EpisodePlayerArgs(seriesId: seriesId, episodeId: locked);
    expect(
      container
          .read(episodePlayerNotifierProvider(args))
          .valueOrNull
          ?.controller,
      isNull,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Unlock episode'));
    await apiWait(
      tester,
      () => find.text('Confirm unlock').evaluate().isNotEmpty,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await apiWait(
      tester,
      () => find.text('Media not configured').evaluate().isNotEmpty,
    );
    expect(session.user!.coins, 120);
    expect(session.user!.bonus, 30);
    expect(session.user!.unlockedEpisodeIds, contains(locked));
    expect(
      container
          .read(episodePlayerNotifierProvider(args))
          .valueOrNull
          ?.controller,
      isNull,
    );
    await session.unlock(locked);
    expect(session.user!.bonus, 30);
    final duplicate = await session.api.request(
      'POST',
      'episodes/$locked/unlock',
      authenticated: true,
      idempotencyKey: 'phase2c-emulator-repeat-001',
    );
    expect(apiMap(duplicate['data'])['already_unlocked'], isTrue);
    await expectLater(
      session.api.request(
        'POST',
        'episodes/$expensive/unlock',
        authenticated: true,
        idempotencyKey: 'phase2c-emulator-insufficient-001',
      ),
      throwsA(
        // Episode 4 is behind the still-unowned paid Episode 3.
        // Financial insufficiency is checked only after ordering is satisfied.
        isA<ApiFailure>()
            .having((e) => e.code, 'code', 'EPISODE_PREREQUISITE_REQUIRED'),
      ),
    );
    await expectLater(
      session.api
          .request('POST', 'episodes/$unowned/playback', authenticated: true),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 403)),
    );
    await expectLater(
      session.api
          .request('POST', 'episodes/$free/playback', authenticated: true),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'MEDIA_NOT_CONFIGURED'),
      ),
    );
    final anonymous = ApiClient(session.api.config);
    addTearDown(anonymous.close);
    await expectLater(
      anonymous.request('POST', 'episodes/$free/playback'),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 401)),
    );
    await expectLater(
      session.api
          .request('POST', 'episodes/99999999/playback', authenticated: true),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 404)),
    );
    await session.recordProgress(
      WatchProgress(
        episodeId: free,
        position: const Duration(seconds: 7),
        duration: const Duration(seconds: 12),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    expect(session.history.single.position.inSeconds, 7);
    router.go('/profile');
    await apiWait(
      tester,
      () =>
          find.text('Paid Coins').evaluate().isNotEmpty &&
          find.text('Watch history').evaluate().isNotEmpty,
    );
    expect(find.text('30'), findsWidgets);
    expect(find.text('120'), findsWidgets);
    router.go('/my-list');
    await apiWait(tester, () => find.text(title).evaluate().isNotEmpty);
    router.go('/player/$seriesId/$locked');
    await apiWait(
      tester,
      () => find.text('Media not configured').evaluate().isNotEmpty,
    );
    expectIndependentComposition(tester);
    debugPrint(
      'LOCAL_API E2E passed: admin-created catalog, form login, server wallet, favorite, unlock confirmation, duplicate prevention, ordering rejection, progress and playback 401/403/404/503.',
    );
  });
}
