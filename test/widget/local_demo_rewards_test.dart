import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/theme/app_theme.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/features/rewards/presentation/rewards_page.dart';

void main() {
  testWidgets('demo rewards fit a phone and update the shared wallet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: localDemoOverrides(store),
        child: MaterialApp(theme: AppTheme.dark(), home: const RewardsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Demo Coins: 120'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Simulate'), 150);
    await tester.ensureVisible(find.text('Simulate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate'));
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Demo Coins: 132'), findsOneWidget);
    await tester.ensureVisible(find.text('Claim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Coins: 137'), findsOneWidget);
    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Coins: 137'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
