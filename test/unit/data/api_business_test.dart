// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/data/api/api_business.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/api/api_repositories.dart';
import 'package:dramamei/domain/entities/episode.dart';
import 'package:dramamei/features/episode_player/application/episode_access.dart';
import 'api_integration_test.dart' show FixtureTransport, MemorySessionStore;

class BusinessTransport extends FixtureTransport {
  bool adsEnabled = false, verified = false, forcePassword = false, vip = false;
  final rewardRequests = <String>[];
  Map<String, String>? playbackHeaders;
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    final path = uri.path.replaceFirst('/api/v1/', '');
    ApiResponse ok(Object data) => ApiResponse(200, jsonEncode({'data': data}));
    if (path == 'rewards') {
      return ok({
        'ads_enabled': adsEnabled,
        'coins_per_ad': adsEnabled ? 10 : 0,
        'daily_ad_limit': adsEnabled ? 2 : 0,
        'verified_ads_today': 0,
        'tasks': <Map<String, dynamic>>[],
      });
    }
    if (path == 'rewards/ad-intents') {
      rewardRequests.add(path);
      return ok({'nonce': 'a' * 64, 'user_id': '1', 'ad_unit_id': 'test-unit'});
    }
    if (path.startsWith('rewards/ad-intents/')) {
      rewardRequests.add(path);
      return ok({'status': verified ? 'verified' : 'pending'});
    }
    if (path == 'me') {
      final result =
          await super.send(uri, method, headers, body, timeout, cancellation);
      final data = apiMap(jsonDecode(result.body));
      final profile = apiMap(data['data']);
      return ok({
        ...profile,
        'is_vip': vip,
        'vip_expires_at':
            DateTime.now().add(const Duration(days: 30)).toIso8601String(),
        'must_change_password': forcePassword,
        'email_verified': false,
      });
    }
    if (path == 'episodes/1/playback') {
      playbackHeaders = headers;
      return ApiResponse(
        503,
        jsonEncode({
          'error': {'code': 'MEDIA_NOT_CONFIGURED'},
        }),
      );
    }
    if (path == 'account/password' ||
        path == 'auth/forgot-password' ||
        path == 'account/verification') {
      return ok({'changed': true, 'requested': true});
    }
    return super.send(uri, method, headers, body, timeout, cancellation);
  }
}

class CallbackOnlyPresenter implements VerifiedRewardAdPresenter {
  int calls = 0;
  @override
  Future<void> show({
    required String unit,
    required String userId,
    required String nonce,
  }) async {
    calls++;
    expect(unit, 'test-unit');
    expect(userId, '1');
    expect(nonce.length, 64);
  }
}

void main() {
  test('disabled reward configuration never invokes SDK or creates an intent',
      () async {
    final transport = BusinessTransport();
    final presenter = CallbackOnlyPresenter();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8001'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fixture input');
    await expectLater(
      ApiBusiness(
        composition.session,
        presenter: presenter,
        pollDelay: Duration.zero,
      ).watchAd(),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'REWARDS_DISABLED'),
      ),
    );
    expect(presenter.calls, 0);
    expect(transport.rewardRequests, isEmpty);
    expect(composition.session.user!.bonus, 60);
  });
  test(
      'ad callback alone never grants Coins; only verified server balances update',
      () async {
    final transport = BusinessTransport()..adsEnabled = true;
    final presenter = CallbackOnlyPresenter();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8001'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fixture input');
    final business = ApiBusiness(
      composition.session,
      presenter: presenter,
      pollDelay: Duration.zero,
    );
    expect(await business.watchAd(), false);
    expect(composition.session.user!.bonus, 60);
    expect(transport.bonus, 60);
    transport.verified = true;
    transport.bonus = 70;
    expect(await business.watchAd(), true);
    expect(composition.session.user!.bonus, 70);
    expect(presenter.calls, 2);
  });
  test('guest playback sends no token and remains fail-closed', () async {
    final transport = BusinessTransport();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8001'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await expectLater(
      ApiVideoSource(composition.client)
          .playableUrl(seriesId: '1', episodeId: '1', storagePath: ''),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'MEDIA_NOT_CONFIGURED'),
      ),
    );
    expect(transport.playbackHeaders!.containsKey('Authorization'), false);
    expect(composition.session.user, isNull);
  });
  test(
      'mandatory password change avoids protected wallet requests and clears session after change',
      () async {
    final transport = BusinessTransport()..forcePassword = true;
    final store = MemorySessionStore();
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8001'),
      storage: store,
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fixture input');
    expect(composition.session.mustChangePassword, true);
    expect(transport.calls.contains('GET wallet'), false);
    await composition.session
        .changePassword('old', 'NewPassword!123', 'NewPassword!123');
    expect(composition.session.user, isNull);
    expect(store.value, isNull);
  });
  test(
      'VIP snapshot enables all paid episodes while explicit FREE stays public',
      () async {
    final transport = BusinessTransport()..vip = true;
    final composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8001'),
      storage: MemorySessionStore(),
      transport: transport,
    );
    addTearDown(composition.session.dispose);
    await composition.session
        .signInWithEmail('viewer@fixture.invalid', 'fixture input');
    const target = Episode(
      id: '5',
      seriesId: '1',
      order: 5,
      durationSec: 12,
      videoUrl: '',
      thumbnailUrl: '',
      bonusUnlockCost: 30,
    );
    expect(
      sequentialAccessFor(target, composition.session.user, [target]),
      EpisodeAccessState.open,
    );
    expect(
      accessFor(
        target,
        composition.session.user!.copyWith(
          vipExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ),
      EpisodeAccessState.bonusRequired,
    );
    final free = target.copyWith(bonusUnlockCost: null);
    final vipOnly = free.copyWith(isVipLocked: true);
    final expired = composition.session.user!.copyWith(
      vipExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    expect(accessFor(vipOnly, expired), EpisodeAccessState.vipRequired);
    expect(
      accessFor(vipOnly, expired.copyWith(unlockedEpisodeIds: [vipOnly.id])),
      EpisodeAccessState.open,
    );
    expect(
      sequentialAccessFor(free, null, [target, free]),
      EpisodeAccessState.open,
    );
  });
}
