// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user.dart';
import '../../domain/interfaces/auth_gateway.dart';
import '../../domain/interfaces/watch_progress_repository.dart';
import 'api_catalog.dart';
import 'api_client.dart';
import 'api_ledger_entry.dart';
import 'secure_session_store.dart';

class ApiSession extends ChangeNotifier implements AuthGateway {
  ApiSession(this.api, this.storage, this.episodes) {
    api.onInvalidSession = invalidate;
  }
  final ApiClient api;
  final SecureSessionStore storage;
  final ApiEpisodeRepository episodes;
  final _changes = StreamController<void>.broadcast(sync: true);
  final Map<String, String> _pending = {};
  final Map<String, Future<void>> _unlocks = {};
  Future<void> _writes = Future.value();
  Future<void> _refreshes = Future.value();
  DateTime? _expires;
  int _epoch = 0;
  bool mustChangePassword = false;
  bool emailVerified = false;
  AppUser? user;
  List<Transaction> transactions = [];
  Map<String, ApiLedgerEntry> ledgerDetails = {};
  List<WatchProgress> history = [];

  Stream<T> watch<T>(T Function() value) => Stream<T>.multi((sink) {
        final sub = _changes.stream.listen((_) => sink.add(value()));
        sink.add(value());
        sink.onCancel = sub.cancel;
      });
  void _publish() {
    notifyListeners();
    _changes.add(null);
  }

  @override
  AuthSession? get currentUser => user == null
      ? null
      : AuthSession(
          uid: user!.id,
          email: user!.email,
          displayName: user!.displayName,
        );
  @override
  Stream<AuthSession?> authStateChanges() =>
      watch(() => currentUser).distinct((a, b) => a?.uid == b?.uid);

  Future<void> _persist() {
    final value = jsonEncode({
      'token': api.token,
      'expires_at': _expires?.toIso8601String(),
      'pending': Map<String, String>.from(_pending),
    });
    final next = _writes.catchError((_) {}).then((_) => storage.write(value));
    _writes = next;
    return next;
  }

  Future<void> restore() async {
    final stored = await storage.read();
    if (stored == null) return;
    Map<String, dynamic> value;
    try {
      value = apiMap(jsonDecode(stored));
      api.token = value['token'] as String?;
      _expires = DateTime.tryParse(value['expires_at'] as String? ?? '');
      _pending.addAll(Map<String, String>.from(value['pending'] as Map? ?? {}));
    } catch (_) {
      await invalidate();
      return;
    }
    if (api.token == null ||
        _expires == null ||
        !_expires!.isAfter(DateTime.now().toUtc())) {
      await invalidate();
      return;
    }
    try {
      await refresh();
    } on ApiFailure catch (e) {
      if (e.status != 401 && e.code != 'ACCOUNT_DISABLED') rethrow;
    }
  }

  Future<void> invalidate() async {
    ++_epoch;
    api.token = null;
    user = null;
    mustChangePassword = false;
    emailVerified = false;
    _expires = null;
    transactions = [];
    ledgerDetails = {};
    history = [];
    _pending.clear();
    _publish();
    await _writes.catchError((_) {});
    await storage.clear();
  }

  Future<void> refresh() {
    final epoch = _epoch;
    // A post-unlock refresh must not join or be overwritten by a snapshot
    // started before the debit. Queue complete snapshots in request order.
    final next = _refreshes.catchError((_) {}).then((_) {
      if (epoch != _epoch) throw const ApiFailure('CANCELLED');
      return _loadSnapshot(epoch);
    });
    _refreshes = next;
    return next;
  }

  Future<void> _loadSnapshot(int epoch) async {
    final me = await api.request('GET', 'me', authenticated: true);
    final profile = apiMap(me['data']);
    if (epoch != _epoch || api.token == null) {
      throw const ApiFailure('CANCELLED');
    }
    mustChangePassword = profile['must_change_password'] == true;
    emailVerified = profile['email_verified'] == true;
    if (mustChangePassword) {
      user = AppUser(
        id: '${profile['id']}',
        email: profile['email'] as String,
        displayName: profile['name'] as String,
        createdAt: apiTimestamp(profile['created_at'] as String),
      );
      transactions = [];
      ledgerDetails = {};
      history = [];
      _publish();
      return;
    }
    final results = await Future.wait([
      Future.value(me),
      api.request('GET', 'wallet', authenticated: true),
      api.all('favorites'),
      api.all('entitlements'),
      api.all('wallet/transactions'),
      api.all('watch-progress'),
    ]);
    final wallet = apiMap((results[1] as Map)['data']);
    final favorites = results[2] as List<Map<String, dynamic>>;
    final owned = results[3] as List<Map<String, dynamic>>;
    final ledger = results[4] as List<Map<String, dynamic>>;
    final progress = results[5] as List<Map<String, dynamic>>;
    final nextHistory = <WatchProgress>[];
    for (final row in progress) {
      try {
        final episode = await episodes.byId('${row['episode_id']}');
        nextHistory.add(
          WatchProgress(
            episodeId: episode.id,
            position: Duration(seconds: row['position_seconds'] as int),
            duration: Duration(seconds: episode.durationSec),
            updatedAt: apiTimestamp(row['updated_at'] as String),
          ),
        );
      } on ApiFailure catch (e) {
        if (e.status != 404) rethrow;
      }
    }
    if (epoch != _epoch || api.token == null) {
      throw const ApiFailure('CANCELLED');
    }
    user = AppUser(
      id: '${profile['id']}',
      email: profile['email'] as String,
      displayName: profile['name'] as String,
      createdAt: apiTimestamp(profile['created_at'] as String),
      isVip: profile['is_vip'] == true,
      vipExpiresAt:
          DateTime.tryParse(profile['vip_expires_at'] as String? ?? ''),
      coins: wallet['paid_coins'] as int,
      bonus: wallet['bonus_coins'] as int,
      favoriteSeriesIds: favorites.map((r) => '${r['id']}').toList(),
      unlockedEpisodeIds: owned.map((r) => '${r['episode_id']}').toList(),
    );
    ledgerDetails = {
      for (final row in ledger) '${row['id']}': ApiLedgerEntry(row),
    };
    transactions = ledger
        .map(
          (r) => Transaction(
            id: '${r['id']}',
            userId: user!.id,
            type: switch (r['type']) {
              'episode_unlock' => TxType.spend,
              'refund' => TxType.refund,
              'ad_reward' || 'task_reward' => TxType.adReward,
              _ => TxType.purchase
            },
            coinsDelta: r['paid_delta'] as int,
            bonusDelta: r['bonus_delta'] as int,
            reference:
                r['episode_id'] == null ? null : 'episode:${r['episode_id']}',
            at: apiTimestamp(r['created_at'] as String),
          ),
        )
        .toList();
    history = nextHistory;
    _publish();
  }

  Future<AuthSession> _login(String path, Map<String, dynamic> body) async {
    final result =
        apiMap((await api.request('POST', path, body: body))['data']);
    ++_epoch;
    api.token = result['token'] as String;
    _expires = DateTime.parse(result['expires_at'] as String);
    _pending.clear();
    await _persist();
    await refresh();
    return currentUser!;
  }

  @override
  Future<AuthSession> signInWithEmail(String email, String password) =>
      _login('auth/login', {'email': email, 'password': password});
  Future<AuthSession> registerNamed(
    String name,
    String email,
    String password,
  ) =>
      _login(
        'auth/register',
        {'name': name, 'email': email, 'password': password},
      );
  @override
  Future<AuthSession> registerWithEmail(String email, String password) =>
      registerNamed(email.split('@').first, email, password);
  @override
  Future<void> signOut() async {
    if (api.token != null) {
      try {
        await api.request('POST', 'auth/logout', authenticated: true);
      } on ApiFailure catch (e) {
        if (e.status != 401) rethrow;
      }
    }
    await invalidate();
  }

  Future<void> setSaved(String id, bool saved) async {
    await api.request(
      saved ? 'PUT' : 'DELETE',
      'favorites/$id',
      authenticated: true,
    );
    await refresh();
  }

  Future<void> recordProgress(WatchProgress progress) async {
    await api.request(
      'PUT',
      'episodes/${progress.episodeId}/progress',
      authenticated: true,
      body: {'position_seconds': progress.position.inSeconds},
    );
    await refresh();
  }

  Future<void> unlock(String episodeId) {
    final existing = _unlocks[episodeId];
    if (existing != null) return existing;
    final operation = _unlock(episodeId);
    _unlocks[episodeId] = operation;
    return operation.whenComplete(() => _unlocks.remove(episodeId));
  }

  Future<void> _unlock(String episodeId) async {
    if (currentUser == null) {
      throw const ApiFailure('UNAUTHENTICATED', status: 401);
    }
    final epoch = _epoch;
    final keyId = '${currentUser!.uid}:$episodeId';
    final key = _pending.putIfAbsent(
      keyId,
      () => List.generate(
        24,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join(),
    );
    await _persist(); // Durable before any potentially ambiguous debit.
    if (epoch != _epoch) throw const ApiFailure('CANCELLED');
    await api.request(
      'POST',
      'episodes/$episodeId/unlock',
      authenticated: true,
      idempotencyKey: key,
    );
    if (epoch != _epoch) throw const ApiFailure('CANCELLED');
    await refresh();
    _pending.remove(keyId);
    await _persist();
  }

  @override
  Future<AuthSession?> signInWithGoogle() async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  Future<void> sendPasswordReset(String email) async {
    await api.request('POST', 'auth/forgot-password', body: {'email': email});
  }

  @override
  Future<void> sendEmailVerification() async {
    await api.request('POST', 'account/verification', authenticated: true);
  }

  Future<void> changePassword(
    String current,
    String password,
    String confirmation,
  ) async {
    await api.request(
      'POST',
      'account/password',
      authenticated: true,
      body: {
        'current_password': current,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
    await invalidate();
  }

  @override
  Future<void> deleteCurrentUser() async =>
      throw const ApiFailure('UNSUPPORTED');
  @override
  void dispose() {
    api.close();
    _changes.close();
    super.dispose();
  }
}
