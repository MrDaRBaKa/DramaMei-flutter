// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/core/env/app_environment.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/api/api_repositories.dart';
import 'api_integration_test.dart' show MemorySessionStore;

void main() {
  test('production accepts HTTPS DNS and normalizes the existing v1 contract',
      () {
    for (final host in [
      'https://api.dramamei.online',
      'https://api.example.com/api/v1/',
    ]) {
      final config = ApiConfig.production(host);
      expect(config.base.path, '/api/v1/');
      expect(config.origin.scheme, 'https');
    }
  });
  test('production rejects HTTP, IP addresses and embedded credentials', () {
    for (final value in [
      'http://api.dramamei.online',
      'https://127.0.0.1',
      'https://[::1]',
      'https://user:secret@api.example.com',
      'https://api.example.com?key=test',
      'https://api.example.com/#fragment',
      'https://api.example.com/other',
      'https://localhost',
    ]) {
      expect(() => ApiConfig.production(value), throwsArgumentError);
    }
    expect(
      () => ApiConfig('http://10.0.2.2:8000', isRelease: true),
      throwsArgumentError,
    );
    expect(
      () => LocalApiComposition(
        ApiConfig('http://127.0.0.1:8001'),
        environment: AppEnvironment.production,
      ),
      throwsArgumentError,
    );
  });
  test(
      'production composition uses server repositories and disables simulated rewards',
      () async {
    final composition = LocalApiComposition(
      ApiConfig.production('https://api.dramamei.online'),
      storage: MemorySessionStore(),
      environment: AppEnvironment.production,
    );
    final container = ProviderContainer(overrides: composition.overrides);
    addTearDown(container.dispose);
    addTearDown(composition.session.dispose);
    expect(container.read(appEnvironmentProvider), AppEnvironment.production);
    expect(container.read(isLocalApiProvider), isTrue);
    expect(
      container.read(walletRepositoryProvider),
      isA<ApiWalletRepository>(),
    );
    await expectLater(
      container.read(walletRepositoryProvider).claimSimulatedReward(),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'UNSUPPORTED'),
      ),
    );
  });
}
