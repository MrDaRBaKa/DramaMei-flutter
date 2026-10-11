import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/bootstrap/local_api_bootstrap.dart';
import 'package:dramamei/bootstrap/local_demo_bootstrap.dart';
import 'package:dramamei/core/env/app_environment.dart';
import 'package:dramamei/core/providers.dart';
import 'package:dramamei/data/api/api_client.dart';
import 'package:dramamei/data/api/api_repositories.dart';
import 'package:dramamei/data/api/secure_session_store.dart';
import 'package:dramamei/data/demo/demo_store.dart';
import 'package:dramamei/domain/interfaces/watch_progress_repository.dart';

class MemorySessionStore implements SecureSessionStore {
  String? value;
  bool failWrites = false;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    if (failWrites) throw StateError('storage unavailable');
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

class FixtureTransport implements ApiTransport {
  int paid = 120, bonus = 60, deductions = 0;
  bool owned = false,
      saved = false,
      revoked = false,
      dropUnlockResponse = false,
      failRefresh = false;
  int? progress;
  final keys = <String>[];
  final calls = <String>[];
  final bodies = <Object?>[];
  Map<String, dynamic> get episode => {
        'id': 3,
        'series_id': 1,
        'number': 3,
        'title': 'Fixture Episode',
        'duration_seconds': 12,
        'coin_price': 30,
        'accepts_bonus': true,
        'is_free': false,
      };
  Map<String, dynamic> get series => {
        'id': 1,
        'title': 'Fixture Story',
        'description': 'Fictional',
        'cover_path': '/covers/${'a' * 40}.png',
        'category': 'adventure',
        'episode_count': 1,
      };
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
    calls.add('$method $path');
    bodies.add(body);
    ApiResponse ok(Object data, {bool page = false}) => ApiResponse(
          200,
          jsonEncode({
            'data': data,
            if (page)
              'meta': {
                'page': 1,
                'per_page': 50,
                'total': (data as List).length,
                'last_page': 1,
              },
          }),
        );
    ApiResponse error(String code, int status) => ApiResponse(
          status,
          jsonEncode({
            'error': {'code': code, 'message': 'Do not expose server details'},
          }),
        );
    if (path == 'auth/login' || path == 'auth/register') {
      return ok({
        'token': 'fixture-only-token',
        'expires_at':
            DateTime.now().add(const Duration(days: 1)).toIso8601String(),
      });
    }
    if (revoked && headers.containsKey('Authorization')) {
      return error('UNAUTHENTICATED', 401);
    }
    if (failRefresh && path == 'wallet') throw const ApiFailure('CONNECTIVITY');
    switch (path) {
      case 'rewards':
        return ok({
          'ads_enabled': false,
          'coins_per_ad': 0,
          'daily_ad_limit': 0,
          'verified_ads_today': 0,
          'tasks': <Map<String, dynamic>>[],
        });
      case 'subscription-plans':
        return ok({
          'billing_available': false,
          'plans': [
            {
              'id': 1,
              'slug': 'monthly-vip',
              'name_en': 'Monthly VIP',
              'name_ar': 'Monthly VIP',
              'price_minor': 5000,
              'currency': 'EGP',
              'interval_months': 1,
              'all_paid_episodes': true,
            }
          ],
        });
      case 'me':
        return ok({
          'id': 1,
          'email': 'viewer@fixture.invalid',
          'name': 'Fixture Viewer',
          'created_at': '2026-10-09T00:00:00Z',
        });
      case 'auth/logout':
        revoked = true;
        return ok({'revoked': true});
      case 'wallet':
        return ok({'paid_coins': paid, 'bonus_coins': bonus});
      case 'wallet/transactions':
        return ok(
          [
            if (owned)
              {
                'id': 2,
                'episode_id': 3,
                'type': 'episode_unlock',
                'paid_delta': 0,
                'bonus_delta': -30,
                'created_at': '2026-10-09T00:00:00Z',
              },
          ],
          page: true,
        );
      case 'entitlements':
        return ok(
          [
            if (owned) {'episode_id': 3, 'created_at': '2026-10-09T00:00:00Z'},
          ],
          page: true,
        );
      case 'favorites':
        return ok([if (saved) series], page: true);
      case 'favorites/1':
        saved = method == 'PUT';
        return ok({'saved': saved});
      case 'watch-progress':
        return ok(
          [
            if (progress != null)
              {
                'episode_id': 3,
                'position_seconds': progress,
                'updated_at': '2026-10-09T00:00:00Z',
              },
          ],
          page: true,
        );
      case 'episodes/3/progress':
        if (!owned) return error('EPISODE_LOCKED', 403);
        progress = (body as Map)['position_seconds'] as int;
        return ok({'episode_id': 3, 'position_seconds': progress});
      case 'series':
        return ok([series], page: true);
      case 'series/1':
        return ok(series);
      case 'series/1/episodes':
        return ok([episode]);
      case 'episodes/3':
        return ok(episode);
      case 'categories':
        return ok([
          {'slug': 'adventure', 'name_en': 'Adventure', 'name_ar': 'مغامرة'},
        ]);
      case 'episodes/3/playback':
        return error(
          owned ? 'MEDIA_NOT_CONFIGURED' : 'EPISODE_LOCKED',
          owned ? 503 : 403,
        );
      case 'episodes/3/unlock':
        keys.add(headers['Idempotency-Key']!);
        if (!owned) {
          if (paid + bonus < 30) return error('INSUFFICIENT_COINS', 409);
          owned = true;
          deductions++;
          bonus -= 30;
        }
        if (dropUnlockResponse) {
          dropUnlockResponse = false;
          throw const ApiFailure('TIMEOUT');
        }
        return ok({
          'episode_id': 3,
          'transaction_id': 2,
          'already_unlocked': keys.length > 1,
        });
      default:
        return error('HTTP_404', 404);
    }
  }

  @override
  void close() {}
}

class DelayedSnapshotTransport extends FixtureTransport {
  bool holdWallet = false;
  final walletCaptured = Completer<void>();
  final releaseWallet = Completer<void>();
  final unlockCompleted = Completer<void>();
  int walletReadsWhileHeld = 0;
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    final result =
        await super.send(uri, method, headers, body, timeout, cancellation);
    if (holdWallet && uri.path.endsWith('/wallet')) {
      walletReadsWhileHeld++;
      if (!walletCaptured.isCompleted) {
        walletCaptured.complete();
        await releaseWallet.future;
      }
    }
    if (uri.path.endsWith('/unlock') && !unlockCompleted.isCompleted) {
      unlockCompleted.complete();
    }
    return result;
  }
}

void main() {
  test(
      'older wallet refresh cannot overwrite the authoritative unlock snapshot',
      () async {
    final delayed = DelayedSnapshotTransport();
    final app = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: MemorySessionStore(),
      transport: delayed,
    );
    addTearDown(app.session.dispose);
    await app.session
        .signInWithEmail('viewer@fixture.invalid', 'fictional input only');
    delayed.holdWallet = true;
    final prior = app.session.refresh();
    await delayed.walletCaptured.future;
    final unlock = app.session.unlock('3');
    await delayed.unlockCompleted.future;
    await Future<void>.delayed(Duration.zero);
    expect(delayed.walletReadsWhileHeld, 1);
    delayed.releaseWallet.complete();
    await Future.wait([prior, unlock]);
    expect(app.session.user!.bonus, 30);
    expect(app.session.user!.unlockedEpisodeIds, contains('3'));
    expect(delayed.deductions, 1);
  });
  test('API SQL and ISO timestamps resolve to UTC independently of the device',
      () {
    final expected = DateTime.utc(2026, 10, 9, 9, 30);
    expect(apiTimestamp('2026-10-09 09:30:00'), expected);
    expect(apiTimestamp('2026-10-09T09:30:00Z'), expected);
    expect(apiTimestamp('2026-10-09T12:30:00+03:00'), expected);
    expect(apiTimestamp('2026-10-09 09:30:00').isUtc, isTrue);
  });
  late FixtureTransport transport;
  late MemorySessionStore storage;
  late LocalApiComposition composition;
  setUp(() {
    transport = FixtureTransport();
    storage = MemorySessionStore();
    composition = LocalApiComposition(
      ApiConfig('http://127.0.0.1:8000'),
      storage: storage,
      transport: transport,
    );
  });
  tearDown(() => composition.session.dispose());
  Future<void> login() => composition.session
      .signInWithEmail('viewer@fixture.invalid', 'fictional input only');

  test('LOCAL_API parsing and release/foreign URL rejection', () {
    expect(parseAppEnvironment('local_api'), AppEnvironment.localApi);
    expect(ApiConfig('http://10.0.2.2:8000/api/v1').base.path, '/api/v1/');
    for (final value in [
      'http://developer.invalid',
      'http://127.0.0.1:8000/other',
      'http://user:pass@localhost',
      'http://localhost?key=x',
    ]) {
      expect(() => ApiConfig(value), throwsArgumentError);
    }
    expect(
      () => ApiConfig('http://localhost', isRelease: true),
      throwsArgumentError,
    );
  });
  test('LOCAL_API binds server repositories and disables monetization adapters',
      () async {
    final container = ProviderContainer(overrides: composition.overrides);
    addTearDown(container.dispose);
    expect(container.read(seriesRepositoryProvider), same(composition.series));
    expect(
      container.read(episodeRepositoryProvider),
      same(composition.episodes),
    );
    expect(
      container.read(walletRepositoryProvider),
      isA<ApiWalletRepository>(),
    );
    expect(container.read(videoSourceProvider), isA<ApiVideoSource>());
    expect(container.read(authGatewayProvider), same(composition.session));
    expect(await container.read(iapGatewayProvider).getOfferings(), isEmpty);
    await expectLater(
      container.read(adGatewayProvider).showRewarded(),
      throwsA(isA<ApiFailure>()),
    );
  });
  test('LOCAL_DEMO stays backend independent with separate balances', () async {
    final container =
        ProviderContainer(overrides: localDemoOverrides(DemoStore()));
    addTearDown(container.dispose);
    expect(
      (await container.read(currentSessionProvider.future))!.isGuest,
      isTrue,
    );
    expect((await container.read(seriesRepositoryProvider).forYou()).length, 3);
    expect(transport.calls, isEmpty);
  });
  test('catalog maps numeric IDs, same-origin covers and empty private media',
      () async {
    final rows = await composition.series.listPage();
    expect(rows.items.single.id, '1');
    expect(
      rows.items.single.coverUrl,
      startsWith('http://127.0.0.1:8000/covers/'),
    );
    final episode = (await composition.episodes.bySeriesId('1')).single;
    expect(episode.bonusUnlockCost, 30);
    expect(episode.videoUrl, isEmpty);
    expect(await composition.episodes.titleFor('3'), 'Fixture Episode');
    expect((await composition.series.categories()).single.arabic, 'مغامرة');
  });
  test('unknown or external covers never contact another service', () {
    final row = {
      ...transport.series,
      'cover_path': 'https://private.invalid/a.png',
    };
    expect(composition.series.parse(row).coverUrl, isEmpty);
  });
  test('login uses secure storage and real separated server wallet snapshot',
      () async {
    await login();
    expect(composition.session.user!.coins, 120);
    expect(composition.session.user!.bonus, 60);
    expect(storage.value, isNotNull);
    expect(composition.session.currentUser!.isGuest, isFalse);
  });
  test('named registration matches the Laravel form contract', () async {
    await composition.session.registerNamed(
      'Fixture Viewer',
      'viewer@fixture.invalid',
      'fictional input only',
    );
    expect(transport.calls.first, 'POST auth/register');
    expect((transport.bodies.first as Map)['name'], 'Fixture Viewer');
  });
  test('restoration loads profile, balances and entitlement from server',
      () async {
    await login();
    await composition.session.unlock('3');
    final restored = LocalApiComposition(
      composition.client.config,
      storage: storage,
      transport: transport,
    );
    addTearDown(restored.session.dispose);
    await restored.session.restore();
    expect(restored.session.user!.unlockedEpisodeIds, ['3']);
    expect(restored.session.user!.bonus, 30);
  });
  test('locally expired token clears storage without authenticated requests',
      () async {
    storage.value = jsonEncode({
      'token': 'fixture-token',
      'expires_at': '2020-01-01T00:00:00Z',
      'pending': <String, String>{},
    });
    await composition.session.restore();
    expect(composition.session.currentUser, isNull);
    expect(storage.value, isNull);
    expect(transport.calls, isEmpty);
  });
  test('revoked token invalidates session and all user-specific state',
      () async {
    await login();
    transport.revoked = true;
    await expectLater(
      composition.session.refresh(),
      throwsA(isA<ApiFailure>()),
    );
    expect(composition.session.currentUser, isNull);
    expect(composition.session.transactions, isEmpty);
    expect(storage.value, isNull);
  });
  test('connectivity failure during restoration retains token for retry',
      () async {
    await login();
    transport.failRefresh = true;
    final restored = LocalApiComposition(
      composition.client.config,
      storage: storage,
      transport: transport,
    );
    addTearDown(restored.session.dispose);
    await expectLater(restored.session.restore(), throwsA(isA<ApiFailure>()));
    expect(storage.value, isNotNull);
    expect(restored.session.user, isNull);
    transport.failRefresh = false;
    await restored.session.restore();
    expect(restored.session.currentUser, isNotNull);
  });
  test('logout invokes server revocation and clears local identity', () async {
    await login();
    await composition.session.signOut();
    expect(transport.revoked, isTrue);
    expect(storage.value, isNull);
    expect(composition.session.currentUser, isNull);
  });
  test('favorites persist through server refresh and removal', () async {
    await login();
    await composition.session.setSaved('1', true);
    expect(composition.session.user!.favoriteSeriesIds, ['1']);
    await composition.session.setSaved('1', false);
    expect(composition.session.user!.favoriteSeriesIds, isEmpty);
  });
  test('locked progress rejected; authorized progress and resume restored',
      () async {
    await login();
    final row = WatchProgress(
      episodeId: '3',
      position: const Duration(seconds: 7),
      duration: const Duration(seconds: 12),
      updatedAt: nullDate,
    );
    await expectLater(
      composition.session.recordProgress(row),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 403)),
    );
    await composition.session.unlock('3');
    await composition.session.recordProgress(row);
    expect(composition.session.history.single.position.inSeconds, 7);
    expect(composition.session.history.single.duration.inSeconds, 12);
  });
  test('unlock never sends price or balances and refreshes server state',
      () async {
    await login();
    await composition.session.unlock('3');
    expect(composition.session.user!.bonus, 30);
    expect(composition.session.transactions.single.bonusDelta, -30);
    final index = transport.calls.indexOf('POST episodes/3/unlock');
    expect(transport.bodies[index], isNull);
    expect(transport.deductions, 1);
  });
  test('repeat and concurrent unlocks produce a single debit', () async {
    await login();
    await Future.wait(
      [composition.session.unlock('3'), composition.session.unlock('3')],
    );
    await composition.session.unlock('3');
    expect(transport.deductions, 1);
    expect(transport.keys.length, 2);
  });
  test('ambiguous unlock response retains retry key across restart', () async {
    await login();
    transport.dropUnlockResponse = true;
    await expectLater(
      composition.session.unlock('3'),
      throwsA(isA<ApiFailure>().having((e) => e.code, 'code', 'TIMEOUT')),
    );
    final first = transport.keys.single;
    final restored = LocalApiComposition(
      composition.client.config,
      storage: storage,
      transport: transport,
    );
    addTearDown(restored.session.dispose);
    await restored.session.restore();
    await restored.session.unlock('3');
    expect(transport.keys.last, first);
    expect(transport.deductions, 1);
    expect(restored.session.user!.bonus, 30);
  });
  test('secure storage failure prevents unlock transmission', () async {
    await login();
    storage.failWrites = true;
    await expectLater(composition.session.unlock('3'), throwsStateError);
    expect(transport.keys, isEmpty);
    expect(transport.deductions, 0);
  });
  test('insufficient funds never optimistically change balances', () async {
    transport.paid = 0;
    transport.bonus = 0;
    await login();
    await expectLater(
      composition.session.unlock('3'),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'INSUFFICIENT_COINS'),
      ),
    );
    expect(transport.deductions, 0);
    expect(composition.session.user!.unlockedEpisodeIds, isEmpty);
  });
  test('playback 403 and intentional 503 are errors, never demo URLs',
      () async {
    await login();
    final repo = ProviderContainer(overrides: composition.overrides);
    addTearDown(repo.dispose);
    Future<String> play() => repo
        .read(videoSourceProvider)
        .playableUrl(seriesId: '1', episodeId: '3', storagePath: 'ignored');
    await expectLater(
      play(),
      throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 403)),
    );
    await composition.session.unlock('3');
    await expectLater(
      play(),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'MEDIA_NOT_CONFIGURED'),
      ),
    );
  });
  test('unsupported API operations do not grant demo credits', () async {
    await login();
    final repo = ProviderContainer(overrides: composition.overrides);
    addTearDown(repo.dispose);
    await expectLater(
      repo.read(walletRepositoryProvider).claimSimulatedReward(),
      throwsA(isA<ApiFailure>()),
    );
    await expectLater(
      composition.session.signInWithGoogle(),
      throwsA(isA<ApiFailure>()),
    );
    expect(transport.deductions, 0);
  });
  test('cancelled requests do not reach transport', () async {
    final cancel = ApiCancellation()..cancel();
    await expectLater(
      composition.client.request('GET', 'series', cancellation: cancel),
      throwsA(isA<ApiFailure>().having((e) => e.code, 'code', 'CANCELLED')),
    );
    expect(transport.calls, isEmpty);
  });
  test('native HTTP timeout aborts a delayed local response', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final sub = server.listen((request) {});
    final api = ApiClient(
      ApiConfig('http://127.0.0.1:${server.port}'),
      timeout: const Duration(milliseconds: 50),
    );
    try {
      await expectLater(
        api.request('GET', 'series'),
        throwsA(isA<ApiFailure>().having((e) => e.code, 'code', 'TIMEOUT')),
      );
    } finally {
      api.close();
      await sub.cancel();
      await server.close(force: true);
    }
  });
}

final nullDate = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
