// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/features/discover/presentation/api_catalog_view.dart';
import 'package:dramamei/main.dart' as app;
import 'local_api_test.dart' show apiWait;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'actual Laravel guest catalog, free authorization and paid/reward prompts on Pixel 8',
      (tester) async {
    await app.main();
    await tester.pump();
    await apiWait(
      tester,
      () =>
          find.byType(ApiCatalogView).evaluate().isNotEmpty ||
          find.byType(LoginPage).evaluate().isNotEmpty,
    );
    final initial = find.byType(ApiCatalogView).evaluate().isNotEmpty
        ? find.byType(ApiCatalogView)
        : find.byType(LoginPage);
    final context = tester.element(initial);
    final container = ProviderScope.containerOf(context);
    final appearance = container.read(uiPreferencesProvider);
    final preferences = container.read(uiPreferencesProvider.notifier);
    addTearDown(
      () => preferences.select(
        language: appearance.language,
        theme: appearance.theme,
      ),
    );
    await tester.runAsync(() => preferences.select(language: 'en'));
    await tester.pump();
    final session = ProviderScope.containerOf(context).read(apiSessionProvider);
    final router = GoRouter.of(context);
    if (session.currentUser != null) {
      expect(
        session.currentUser!.email,
        const String.fromEnvironment('FIXTURE_EMAIL'),
        reason: 'Do not replace an unrelated account session.',
      );
      await session.signOut();
    }
    router.go('/login');
    await apiWait(tester, () => find.byType(LoginPage).evaluate().isNotEmpty);
    await tester.scrollUntilVisible(
      find.text('Continue as guest'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Continue as guest'));
    await apiWait(
      tester,
      () => find.byType(ApiCatalogView).evaluate().isNotEmpty,
    );
    expect(session.user, isNull);
    const series = String.fromEnvironment('FIXTURE_SERIES');
    const free = String.fromEnvironment('FIXTURE_FREE');
    const paid = String.fromEnvironment('FIXTURE_LOCKED');
    router.go('/player/$series/$free');
    await apiWait(
      tester,
      () => find.text('Media not configured').evaluate().isNotEmpty,
    );
    expect(session.api.token, isNull);
    router.go('/player/$series/$paid');
    await apiWait(
      tester,
      () => find.text('Sign in to unlock paid episodes').evaluate().isNotEmpty,
    );
    router.go('/rewards');
    await apiWait(
      tester,
      () => find.text('Sign in to earn bonus').evaluate().isNotEmpty,
    );
    router.go('/subscribe');
    await apiWait(
      tester,
      () => find.text('Sign in to subscribe').evaluate().isNotEmpty,
    );
    expect(
      find.text('All paid episodes while your subscription is valid.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Payments are not configured. No charges or activation are possible.',
      ),
      findsOneWidget,
    );
    // Restore only the explicitly provided fictional test account for the local demo.
    router.go('/login');
    await session.signInWithEmail(
      const String.fromEnvironment('FIXTURE_EMAIL'),
      const String.fromEnvironment('FIXTURE_PASSWORD'),
    );
    router.go('/discover');
    await apiWait(
      tester,
      () => find.byType(ApiCatalogView).evaluate().isNotEmpty,
    );
    expect(session.user!.coins, 120);
    expect(session.user!.bonus, 30);
  });
}
