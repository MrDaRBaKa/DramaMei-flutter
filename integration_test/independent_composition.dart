// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/app.dart';
import 'package:dramamei/core/env/app_environment.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/data/api/api_repositories.dart';
import 'package:dramamei/data/api/api_session.dart';
import 'package:dramamei/data/demo/local_demo_services.dart';

/// Runtime replacement for the old empty-Firebase-app assertion.
/// SDK/plugin absence is also checked independently by host architecture tests.
void expectIndependentComposition(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(DramaMeiApp)),
  );
  final environment = container.read(appEnvironmentProvider);
  if (environment == AppEnvironment.localApi) {
    expect(container.read(authGatewayProvider), isA<ApiSession>());
    expect(
        container.read(walletRepositoryProvider), isA<ApiWalletRepository>(),);
    expect(container.read(videoSourceProvider), isA<ApiVideoSource>());
    expect(
      container.read(episodeEntitlementRepositoryProvider),
      isA<ApiEntitlementRepository>(),
    );
  } else {
    expect(environment, AppEnvironment.localDemo);
    expect(container.read(authGatewayProvider), isA<LocalDemoAuthGateway>());
    expect(
      container.read(walletRepositoryProvider),
      isA<LocalDemoWalletRepository>(),
    );
    expect(container.read(videoSourceProvider), isA<LocalDemoVideoSource>());
    expect(
      container.read(episodeEntitlementRepositoryProvider),
      isA<LocalDemoEntitlementRepository>(),
    );
  }
}
