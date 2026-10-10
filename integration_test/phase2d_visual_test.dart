import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/main.dart' as app;
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'phase2d_capture.dart';

Future<void> settleNative(WidgetTester tester, [int count = 12]) async {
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
  testWidgets('Pixel 8 visual and runtime preference verification',
      (tester) async {
    await app.main();
    await tester.pump();
    for (var i = 0;
        i < 100 &&
            find.byType(DiscoverPage).evaluate().isEmpty &&
            find.byType(LoginPage).evaluate().isEmpty;
        i++) {
      await settleNative(tester, 1);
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
      await settleNative(tester);
    }
    expect(find.byType(DiscoverPage), findsOneWidget);
    final context = tester.element(find.byType(DiscoverPage));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final preferences = container.read(uiPreferencesProvider.notifier);
    await tester.runAsync(() => preferences.ready);
    final initialUser =
        (await container.read(currentSessionProvider.future))!.uid;
    if (api) {
      expect(
        container.read(apiSessionProvider).currentUser!.email,
        const String.fromEnvironment('FIXTURE_EMAIL'),
        reason: 'Do not use another viewer session.',
      );
    }
    const series = api ? String.fromEnvironment('FIXTURE_SERIES') : 'lantern';
    const locked =
        api ? String.fromEnvironment('FIXTURE_UNOWNED') : 'lantern_e3';
    const free = api ? String.fromEnvironment('FIXTURE_FREE') : 'lantern_e1';
    final routes = api
        ? <String, String>{
            'player-locked': '/player/$series/$locked',
            'player-unavailable': '/player/$series/$free',
            'wallet': '/wallet',
            'settings': '/settings',
          }
        : <String, String>{
            'home': '/discover',
            'series': '/series/$series',
            'player': '/player/$series/$free',
            'wallet': '/wallet',
            'rewards': '/rewards',
            'profile': '/profile',
            'settings': '/settings',
          };
    final variants = api
        ? ['en-light', 'ar-dark']
        : ['en-dark', 'ar-dark', 'en-light', 'ar-light'];
    for (final variant in variants) {
      final parts = variant.split('-');
      router.go('/settings');
      await settleNative(tester);
      await tester.tap(find.byKey(ValueKey('language-${parts.first}')));
      await settleNative(tester, 4);
      await tester.ensureVisible(find.byKey(ValueKey('theme-${parts.last}')));
      await tester.tap(find.byKey(ValueKey('theme-${parts.last}')));
      await settleNative(tester, 4);
      for (final entry in routes.entries.where(
        (e) =>
            const String.fromEnvironment('CAPTURE_SCREEN').isEmpty ||
            const String.fromEnvironment('CAPTURE_SCREEN')
                .split(',')
                .contains(e.key),
      )) {
        router.go(entry.value);
        await settleNative(tester, entry.key.contains('player') ? 24 : 12);
        final scaffold = tester.element(find.byType(Scaffold).last);
        expect(
          Directionality.of(scaffold),
          parts.first == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(
          Theme.of(scaffold).brightness,
          parts.last == 'dark' ? Brightness.dark : Brightness.light,
        );
        expect(
          (await container.read(currentSessionProvider.future))!.uid,
          initialUser,
        );
        await nativeScreenshot(
          tester,
          '${api ? 'after-api' : 'after'}/$variant-${entry.key}',
        );
      }
    }
    await tester.runAsync(() async {
      final restored = UiPreferencesNotifier(FileUiPreferenceStore());
      await restored.ready;
      expect(restored.state.language, variants.last.split('-').first);
      expect(restored.state.theme.name, variants.last.split('-').last);
      restored.dispose();
    });
    // Leave the local review device in a predictable state for regression tests.
    await tester.runAsync(
      () => preferences.select(language: 'en', theme: ThemeMode.dark),
    );
    router.go('/discover');
    await settleNative(tester);
  });
}
