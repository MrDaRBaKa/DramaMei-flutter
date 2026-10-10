// Executed against the isolated Phase 2C source by capture_visuals.py --baseline.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:go_router/go_router.dart';
import 'package:dramamei/main.dart' as app;
import 'package:dramamei/features/discover/presentation/discover_page.dart';
import 'phase2d_capture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('original Phase 2C dark English baseline', (tester) async {
    await app.main();
    await tester.pump();
    for (var i = 0;
        i < 60 && find.byType(DiscoverPage).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),);
    }
    expect(find.byType(DiscoverPage), findsOneWidget);
    final router = GoRouter.of(tester.element(find.byType(DiscoverPage)));
    for (final entry in {
      'home': '/discover',
      'series': '/series/lantern',
      'player': '/player/lantern/lantern_e3',
      'rewards': '/rewards',
      'profile': '/profile',
    }.entries) {
      router.go(entry.value);
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),);
      }
      expect(tester.takeException(), isNull);
      await nativeScreenshot(tester, 'before/en-dark-${entry.key}');
    }
  });
}
