import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/l10n/app_strings.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/domain/entities/transaction.dart';
import 'package:dramamei/features/rewards/application/rewards_notifier.dart';
import '../unit/core/ui_preferences_test.dart' show MemoryPreferences;
import '../unit/data/api_integration_test.dart'
    show FixtureTransport, MemorySessionStore;

void main() {
  testWidgets(
      'device Arabic locale and system brightness are resolved automatically',
      (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ar')];
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final store = DemoStore();
    final preferences = MemoryPreferences()
      ..value = {'language': null, 'theme': 'system'};
    final router = buildRouter(requireAuth: false, recordNavigation: false)
      ..go('/settings');
    final container = ProviderContainer(
      overrides: [
        ...localDemoOverrides(store),
        uiPreferenceStoreProvider.overrideWithValue(preferences),
      ],
    );
    await container.read(uiPreferencesProvider.notifier).ready;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    var element = tester.element(find.byType(Scaffold).last);
    expect(Localizations.localeOf(element).languageCode, 'ar');
    expect(Theme.of(element).brightness, Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    await tester.pumpAndSettle();
    element = tester.element(find.byType(Scaffold).last);
    expect(Localizations.localeOf(element).languageCode, 'en');
    expect(Theme.of(element).brightness, Brightness.dark);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    container.dispose();
    await store.dispose();
  });
  for (final language in ['en', 'ar']) {
    for (final theme in ['dark', 'light']) {
      for (final route in ['/wallet', '/login']) {
        testWidgets('API $route uses server data in $language $theme',
            (tester) async {
          tester.view.physicalSize = const Size(360, 840);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final transport = FixtureTransport();
          final composition = LocalApiComposition(
            ApiConfig('http://127.0.0.1:8000'),
            storage: MemorySessionStore(),
            transport: transport,
          );
          if (route == '/wallet') {
            await composition.session.signInWithEmail(
              'viewer@fixture.invalid',
              'fictional input only',
            );
          }
          final preferences = MemoryPreferences()
            ..value = {'language': language, 'theme': theme};
          final router =
              buildRouter(requireAuth: false, recordNavigation: false)
                ..go(route);
          final container = ProviderContainer(
            overrides: [
              ...composition.overrides,
              uiPreferenceStoreProvider.overrideWithValue(preferences),
            ],
          );
          await container.read(uiPreferencesProvider.notifier).ready;
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: DramaMeiApp(router: router),
            ),
          );
          await tester.pumpAndSettle();
          final element = tester.element(find.byType(Scaffold).last);
          expect(
            Directionality.of(element),
            language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            Theme.of(element).brightness,
            theme == 'dark' ? Brightness.dark : Brightness.light,
          );
          if (route == '/wallet') {
            expect(
              tester
                  .widget<Text>(find.byKey(const ValueKey('wallet-total')))
                  .data,
              language == 'ar' ? '١٨٠' : '180',
            );
            expect(
              find.text(const AppStrings(Locale('ar')).text('Paid Coins')),
              language == 'ar' ? findsOneWidget : findsNothing,
            );
          } else {
            for (final field
                in tester.widgetList<TextField>(find.byType(TextField))) {
              expect(field.textDirection, TextDirection.ltr);
            }
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          router.dispose();
          container.dispose();
          composition.session.dispose();
        });
      }
    }
  }
  testWidgets(
      'declined unlock shows a safe localized error and never deducts locally',
      (tester) async {
    final transport = FixtureTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    final router = buildRouter(requireAuth: false, recordNavigation: false)
      ..go('/player/1/3');
    final preferences = MemoryPreferences()
      ..value = {'language': 'ar', 'theme': 'dark'};
    final container = ProviderContainer(
      overrides: [
        ...composition.overrides,
        uiPreferenceStoreProvider.overrideWithValue(preferences),
      ],
    );
    await container.read(uiPreferencesProvider.notifier).ready;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    const strings = AppStrings(Locale('ar'));
    await tester
        .tap(find.widgetWithText(FilledButton, strings.text('Unlock episode')));
    await tester.pumpAndSettle();
    // Model a wallet change on the server after the displayed quote.
    transport.paid = 0;
    transport.bonus = 0;
    await tester
        .tap(find.widgetWithText(FilledButton, strings.text('Confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        strings.text(
          'Not enough eligible Coins. Refresh your wallet and try again.',
        ),
      ),
      findsOneWidget,
    );
    expect(composition.session.user!.coins, 120);
    expect(composition.session.user!.bonus, 60);
    expect(composition.session.user!.unlockedEpisodeIds, isEmpty);
    expect(transport.deductions, 0);
    expect(transport.keys, hasLength(1));
    await tester.tap(find.text(strings.text('Refresh price and wallet')));
    await tester.pumpAndSettle();
    expect(composition.session.user!.coins, 0);
    expect(composition.session.user!.bonus, 0);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(
              FilledButton,
              strings.text('Unlock episode'),
            ),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    container.dispose();
    composition.session.dispose();
  });
  for (final language in ['en', 'ar']) {
    for (final theme in ['dark', 'light']) {
      for (final route in [
        '/discover',
        '/series/lantern',
        '/player/lantern/lantern_e3',
        '/wallet',
        '/rewards',
        '/profile',
        '/settings',
        '/about',
        '/my-list',
        '/history',
      ]) {
        testWidgets(
            '$route renders $language $theme at phone width and large text',
            (tester) async {
          final originalError = FlutterError.onError;
          FlutterError.onError = (details) {
            FlutterError.dumpErrorToConsole(details);
            originalError!(details);
          };
          addTearDown(() => FlutterError.onError = originalError);
          tester.view.physicalSize = const Size(360, 840);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = DemoStore();
          final preferences = MemoryPreferences()
            ..value = {'language': language, 'theme': theme};
          final router =
              buildRouter(requireAuth: false, recordNavigation: false)
                ..go(route);
          final container = ProviderContainer(
            overrides: [
              ...localDemoOverrides(store),
              uiPreferenceStoreProvider.overrideWithValue(preferences),
            ],
          );
          await container.read(uiPreferencesProvider.notifier).ready;
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
                child: DramaMeiApp(router: router),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final element = tester.element(find.byType(Scaffold).last);
          expect(
            Directionality.of(element),
            language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            Theme.of(element).brightness,
            theme == 'dark' ? Brightness.dark : Brightness.light,
          );
          expect(tester.takeException(), isNull);
          // Exercise lower content rather than checking only the first viewport.
          for (final scrollable
              in find.byType(Scrollable).evaluate().toList()) {
            final state =
                (scrollable as StatefulElement).state as ScrollableState;
            if (state.position.axis == Axis.vertical &&
                state.position.hasContentDimensions) {
              state.position.jumpTo(state.position.maxScrollExtent);
            }
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (route == '/wallet') {
            final amount = language == 'ar' ? '+١٢٠' : '+120';
            expect(
              tester.widget<Text>(find.text(amount)).textDirection,
              TextDirection.ltr,
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
          router.dispose();
          container.dispose();
          await store.dispose();
        });
      }
    }
  }
  testWidgets(
      'settings switch language and theme immediately without changing auth, router or wallet',
      (tester) async {
    final store = DemoStore();
    final preferences = MemoryPreferences();
    final router = buildRouter(requireAuth: false, recordNavigation: false)
      ..go('/settings');
    final container = ProviderContainer(
      overrides: [
        ...localDemoOverrides(store),
        uiPreferenceStoreProvider.overrideWithValue(preferences),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-ar')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('theme-light')));
    await tester.tap(find.byKey(const ValueKey('theme-light')));
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/settings');
    expect(
      (await container.read(currentSessionProvider.future))!.uid,
      'demo-guest',
    );
    expect(store.user.coins, 120);
    expect(store.transactions, hasLength(1));
    expect(preferences.value, {'language': 'ar', 'theme': 'light'});
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    container.dispose();
    await store.dispose();
  });
  testWidgets('API rewards screen never constructs the demo rewards controller',
      (tester) async {
    final transport = FixtureTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    final router = buildRouter(requireAuth: false, recordNavigation: false)
      ..go('/rewards');
    final container = ProviderContainer(
      overrides: [
        ...composition.overrides,
        uiPreferenceStoreProvider.overrideWithValue(MemoryPreferences()),
        rewardsNotifierProvider.overrideWith(
          () => throw StateError('Demo reward controller must not be read'),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Simulate'), findsNothing);
    expect(find.text('Claim'), findsNothing);
    expect(find.text('Bonus Coins'), findsOneWidget);
    expect(composition.session.user!.bonus, 60);
    expect(
      transport.calls
          .where((c) => c.startsWith('POST') && !c.contains('auth/login')),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    container.dispose();
    composition.session.dispose();
  });
  test(
      'all API coin mutation entry points fail closed without any request or local credit',
      () async {
    final transport = FixtureTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    final container = ProviderContainer(overrides: composition.overrides);
    final calls = transport.calls.length;
    final user = container.read(userRepositoryProvider);
    final wallet = container.read(walletRepositoryProvider);
    for (final action in <Future<void> Function()>[
      wallet.claimDailyReward,
      wallet.claimSimulatedReward,
      () => user.grantDemoBonus(
            userId: '1',
            type: TxType.adReward,
            amount: 9999,
            reference: 'fictional-regression',
          ),
      () => user.setDailyCheckIn('1', DateTime.now()),
      () => container.read(adGatewayProvider).showRewarded().then((_) {}),
      () => container.read(iapGatewayProvider).restorePurchases(),
    ]) {
      await expectLater(
        action(),
        throwsA(
          isA<ApiFailure>().having((e) => e.code, 'code', 'UNSUPPORTED'),
        ),
      );
    }
    expect(transport.calls.length, calls);
    expect(composition.session.user!.coins, 120);
    expect(composition.session.user!.bonus, 60);
    expect(composition.session.user!.unlockedEpisodeIds, isEmpty);
    expect(transport.deductions, 0);
    container.dispose();
    composition.session.dispose();
  });
  test(
      'appearance changes and demo rewards are isolated from an API composition',
      () async {
    final transport = FixtureTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    final calls = transport.calls.length;
    final demo = DemoStore();
    final container = ProviderContainer(overrides: localDemoOverrides(demo));
    await container.read(walletRepositoryProvider).claimSimulatedReward();
    await container.read(rewardGatewayProvider).unlockEpisode('lantern_e3');
    expect(demo.user.coins, 102);
    expect(demo.user.unlockedEpisodeIds, contains('lantern_e3'));
    expect(composition.session.user!.coins, 120);
    expect(composition.session.user!.bonus, 60);
    expect(transport.calls.length, calls);
    container.dispose();
    await demo.dispose();
    composition.session.dispose();
  });
  test('localized UI literals have Arabic translations', () {
    final pattern = RegExp(
      r"(?:LText\(|\.t\(|SectionHeading\(|StatusPill\(|title:|message:)\s*'([^'\n]*)'",
    );
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              f.path.endsWith('.dart') &&
              (f.path.contains('presentation') || f.path.contains('widgets')),
        )) {
      for (final match in pattern.allMatches(file.readAsStringSync())) {
        final key = match[1]!;
        if (!key.contains(r'$')) {
          expect(
            arabicMessages.containsKey(key),
            isTrue,
            reason: '${file.path}: $key',
          );
        }
      }
    }
  });
}
