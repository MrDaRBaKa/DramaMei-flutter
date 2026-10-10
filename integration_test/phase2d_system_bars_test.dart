import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'package:dramamei/main.dart' as app;
import 'phase2d_capture.dart';
import 'phase2d_corrections_test.dart' show eventuallyNative;
import 'phase2d_visual_test.dart' show settleNative;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const api = String.fromEnvironment('APP_ENV') == 'local_api';
  testWidgets(
      'normal system bar contrast restored after immersive playback in every appearance',
      (tester) async {
    await app.main();
    await tester.pump();
    await eventuallyNative(
        tester, () => find.byType(DiscoverPage).evaluate().isNotEmpty,);
    final context = tester.element(find.byType(DiscoverPage));
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final preferences = container.read(uiPreferencesProvider.notifier);
    const series = api ? String.fromEnvironment('FIXTURE_SERIES') : 'lantern';
    const later =
        api ? String.fromEnvironment('FIXTURE_UNOWNED') : 'lantern_e5';
    for (final variant in ['en-dark', 'ar-dark', 'en-light', 'ar-light']) {
      final parts = variant.split('-');
      router.go('/settings');
      await settleNative(tester, 4);
      await tester.runAsync(() => preferences.select(
          language: parts[0],
          theme: parts[1] == 'dark' ? ThemeMode.dark : ThemeMode.light,),);
      router.go('/player/$series/$later');
      await settleNative(tester, 8);
      router.go('/shorts');
      await settleNative(tester, 16);
      expect(SystemChrome.latestStyle!.statusBarIconBrightness,
          api || parts[1] == 'dark' ? Brightness.light : Brightness.dark,);
      Future<void> photo(String screen) => nativeScreenshot(tester,
          '${api ? 'corrections-api' : 'corrections-demo'}/$variant-$screen',);
      await photo('free-promotional-reels');
      await tester.tap(
          find.byKey(const ValueKey('trailer-watch-series')).hitTestable(),);
      await settleNative(tester, 8);
      expect(SystemChrome.latestStyle!.statusBarIconBrightness,
          parts[1] == 'dark' ? Brightness.light : Brightness.dark,);
      await photo('trailer-to-series');
      await tester.drag(
          find.byType(CustomScrollView).first, const Offset(0, -260),);
      await settleNative(tester, 4);
      expect(find.byKey(const ValueKey('continue-position')), findsOneWidget);
      await photo('continue-watching');
    }
    await tester.runAsync(
        () => preferences.select(language: 'en', theme: ThemeMode.dark),);
    router.go('/series/$series');
    await settleNative(tester, 8);
  });
}
