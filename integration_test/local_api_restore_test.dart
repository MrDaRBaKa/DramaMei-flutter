import 'independent_composition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/l10n/app_strings.dart';
import 'package:dramamei/features/auth/presentation/login_page.dart';
import 'package:dramamei/features/discover/presentation/api_catalog_view.dart';
import 'package:dramamei/main.dart' as app;
import 'local_api_test.dart' show apiWait;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'native stored session survives a separate app process and sign-in',
      (tester) async {
    const series = String.fromEnvironment('FIXTURE_SERIES');
    const locked = String.fromEnvironment('FIXTURE_LOCKED');
    await app.main();
    await tester.pump();
    await apiWait(
      tester,
      () => find.byType(ApiCatalogView).evaluate().isNotEmpty,
    );
    final context = tester.element(find.byType(ApiCatalogView));
    final mediaTitle = context.t('Media not configured');
    final paidLabel = context.t('Paid Coins');
    final session = ProviderScope.containerOf(context).read(apiSessionProvider);
    expect(find.byType(LoginPage), findsNothing);
    expect(session.user!.coins, 120);
    expect(session.user!.bonus, 30);
    expect(session.user!.unlockedEpisodeIds, contains(locked));
    expect(session.user!.favoriteSeriesIds, contains(series));
    expect(session.history.single.position.inSeconds, 7);
    final router = GoRouter.of(context);
    router.go('/player/$series/$locked');
    await apiWait(
      tester,
      () => find.text(mediaTitle).evaluate().isNotEmpty,
    );
    await session.signOut();
    // The public player now remains available to guests; choose sign-in explicitly.
    router.go('/login');
    await apiWait(tester, () => find.byType(LoginPage).evaluate().isNotEmpty);
    await session.signInWithEmail(
      const String.fromEnvironment('FIXTURE_EMAIL'),
      const String.fromEnvironment('FIXTURE_PASSWORD'),
    );
    await apiWait(
      tester,
      () => find.byType(ApiCatalogView).evaluate().isNotEmpty,
    );
    expect(session.user!.bonus, 30);
    expect(session.user!.unlockedEpisodeIds, contains(locked));
    expectIndependentComposition(tester);
    router.go('/profile');
    await apiWait(tester, () => find.text(paidLabel).evaluate().isNotEmpty);
    // Deliberately keep this fixture session for the manual LOCAL_API demo.
  });
}
