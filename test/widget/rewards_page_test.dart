import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/features/rewards/presentation/rewards_page.dart';

void main() {
  testWidgets('signed-out users see a sign-in prompt on Rewards', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSessionProvider.overrideWith((_) => Stream.value(null)),
        ],
        child: const MaterialApp(home: RewardsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to earn bonus'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Claim'), findsNothing);
    expect(find.text('Watch'), findsNothing);
  });
}
