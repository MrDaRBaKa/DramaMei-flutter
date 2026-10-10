import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/router/app_router.dart';
import 'package:dramamei/data/demo/demo_store.dart';

void main() {
  testWidgets('cold start navigates to independent DramaMei discover',
      (tester) async {
    final store = DemoStore();
    final router = buildRouter(requireAuth: false, recordNavigation: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: localDemoOverrides(store),
        child: DramaMeiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DramaMei'), findsOneWidget);
    expect(find.text('Discover'), findsWidgets);
    router.dispose();
    await store.dispose();
  });
}
