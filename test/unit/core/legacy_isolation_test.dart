import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/core/env/app_environment.dart';
import 'package:dramamei/core/providers.dart';

void main() {
  test('every environment requires explicit independent backend composition',
      () {
    for (final environment in AppEnvironment.values) {
      final container = ProviderContainer(
        overrides: [appEnvironmentProvider.overrideWithValue(environment)],
      );
      final services = <ProviderBase<Object>>[
        authGatewayProvider,
        seriesRepositoryProvider,
        episodeRepositoryProvider,
        userRepositoryProvider,
        transactionRepositoryProvider,
        walletRepositoryProvider,
        favoritesRepositoryProvider,
        watchProgressRepositoryProvider,
        episodeEntitlementRepositoryProvider,
        socialActionsGatewayProvider,
        rewardGatewayProvider,
        videoSourceProvider,
        promotionalReelRepositoryProvider,
        adGatewayProvider,
        iapGatewayProvider,
      ];
      for (final service in services) {
        expect(() => container.read(service), throwsStateError);
      }
      container.dispose();
    }
  });
}
