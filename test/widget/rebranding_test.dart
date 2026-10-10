import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/core/settings/ui_preferences.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/core/l10n/app_strings.dart';
import '../unit/core/ui_preferences_test.dart' show MemoryPreferences;

void main() {
  testWidgets(
      'runtime brand and license screen follow language without wallet changes',
      (tester) async {
    final store = DemoStore();
    final preferences = MemoryPreferences()
      ..value = {'language': 'en', 'theme': 'dark'};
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
    for (final language in ['en', 'ar']) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('language-$language')),
        -150,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('language-$language')));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).last);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      final brand = language == 'ar' ? 'دراما مي' : 'DramaMei';
      expect(app.onGenerateTitle!(context), brand);
      router.go('/about');
      await tester.pumpAndSettle();
      expect(find.textContaining('Mahmoud Fouda'), findsNothing);
      expect(find.textContaining('mahmoud0019@gmail.com'), findsNothing);
      final legal = AppStrings(Locale(language)).text('Legal information');
      await tester.scrollUntilVisible(find.text(legal), 150);
      await tester.tap(find.text(legal));
      await tester.pumpAndSettle();
      final label =
          language == 'ar' ? 'تراخيص المصادر المفتوحة' : 'Open-source licenses';
      await tester.scrollUntilVisible(find.text(label), 150);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text(brand), findsOneWidget);
      Navigator.of(tester.element(find.byType(LicensePage))).pop();
      await tester.pumpAndSettle();
      router.go('/settings');
      await tester.pumpAndSettle();
    }
    expect(store.user.coins, 120);
    expect(store.transactions, hasLength(1));
    expect(store.user.unlockedEpisodeIds, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    container.dispose();
    await store.dispose();
  });
}
