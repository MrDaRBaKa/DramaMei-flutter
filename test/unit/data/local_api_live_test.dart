import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/api/api_repositories.dart';
import 'api_integration_test.dart' show MemorySessionStore;

void main() {
  test(
    'opt-in real Laravel HTTP rejects forged client balances and entitlements',
    () async {
      final fixture = jsonDecode(
        await File(
          const String.fromEnvironment(
            'LOCAL_FIXTURE_FILE',
            defaultValue: 'build/phase2c-local-fixture.json',
          ),
        ).readAsString(),
      ) as Map<String, dynamic>;
      final composition = LocalApiComposition(
        ApiConfig(
          const String.fromEnvironment(
            'LOCAL_TEST_API_URL',
            defaultValue: 'http://127.0.0.1:8001',
          ),
        ),
        storage: MemorySessionStore(),
      );
      addTearDown(composition.session.dispose);
      await composition.session.signInWithEmail(
        fixture['FIXTURE_EMAIL'] as String,
        fixture['FIXTURE_PASSWORD'] as String,
      );
      expect(composition.session.user, isNotNull);
      expect(composition.session.user!.coins, 120);
      final series =
          await composition.series.byId(fixture['FIXTURE_SERIES'] as String);
      expect(series.title, fixture['FIXTURE_TITLE']);
      final episodes = await composition.episodes.bySeriesId(series.id);
      expect(episodes.length, 4);
      final original = composition.session.user!;
      final originalLedger = List.of(composition.session.transactions);
      final locked = episodes.firstWhere(
        (e) =>
            e.bonusUnlockCost != null &&
            !original.unlockedEpisodeIds.contains(e.id),
      );
      // A modified client can display arbitrary cached numbers. These values
      // confer no server authority or private-media entitlement.
      composition.session.user = original.copyWith(
        coins: 999999,
        bonus: 999999,
        unlockedEpisodeIds: [...original.unlockedEpisodeIds, locked.id],
      );
      await expectLater(
        ApiWalletRepository(composition.session).claimSimulatedReward(),
        throwsA(
          isA<ApiFailure>().having((e) => e.code, 'code', 'UNSUPPORTED'),
        ),
      );
      await expectLater(
        composition.client.request(
          'POST',
          'episodes/${locked.id}/playback',
          authenticated: true,
        ),
        throwsA(
          isA<ApiFailure>().having(
            (e) => e.code,
            'code',
            anyOf('EPISODE_LOCKED', 'EPISODE_PREREQUISITE_REQUIRED'),
          ),
        ),
      );
      await expectLater(
        composition.client.request(
          'POST',
          'episodes/${locked.id}/unlock',
          authenticated: true,
          idempotencyKey: 'brand-tamper-rejected-001',
          body: {
            'price': 0,
            'paid_balance': 999999,
            'bonus_balance': 999999,
          },
        ),
        throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 422)),
      );
      await composition.session.refresh();
      expect(composition.session.user, original);
      expect(composition.session.transactions, originalLedger);
      await composition.session.signOut();
    },
    skip: !const bool.fromEnvironment('RUN_LOCAL_HTTP_TEST'),
  );
}
