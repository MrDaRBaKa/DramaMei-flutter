// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';

import '../../domain/entities/episode.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user.dart';
import '../../domain/interfaces/watch_progress_repository.dart';
import 'demo_catalog.dart';
import 'demo_state_store.dart';
import '../../features/episode_player/application/episode_access.dart';

/// One process-local source of truth. Never reads or writes remote services.
/// Mutations are synchronous before notification, so racing unlocks deduct once.
class DemoStore {
  DemoStore({DateTime Function()? clock, this.persistence})
      : clock = clock ?? DateTime.now {
    user = AppUser(
      id: 'demo-guest',
      email: 'guest@dramamei.invalid',
      displayName: 'Demo Guest',
      coins: 120,
      createdAt: now,
    );
    _transactions.add(
      Transaction(
        id: 'demo-welcome',
        userId: user.id,
        type: TxType.refund,
        coinsDelta: 120,
        bonusDelta: 0,
        reference: 'demo:welcome',
        at: now,
      ),
    );
  }

  final DateTime Function() clock;
  final DemoStateStore? persistence;
  Future<void> _writes = Future.value();
  bool persistenceFailed = false;

  Future<void> restore() async {
    try {
      final state = await persistence?.read();
      if (state == null || state['version'] != 1) return;
      final restoredUser =
          AppUser.fromJson(Map<String, dynamic>.from(state['user'] as Map));
      if (restoredUser.id != 'demo-guest' || restoredUser.coins < 0) return;
      final restoredTransactions = (state['transactions'] as List)
          .map((t) => Transaction.fromJson(Map<String, dynamic>.from(t as Map)))
          .toList();
      final restoredProgress = (state['progress'] as List)
          .map((p) {
            final row = Map<String, dynamic>.from(p as Map);
            return WatchProgress(
                episodeId: row['episode'] as String,
                position: Duration(milliseconds: row['position'] as int),
                duration: Duration(milliseconds: row['duration'] as int),
                updatedAt: DateTime.parse(row['at'] as String),);
          })
          .where((p) =>
              catalog.episodes.any((e) => e.id == p.episodeId) &&
              p.position >= Duration.zero &&
              p.position <= p.duration,)
          .toList();
      user = restoredUser;
      _transactions
        ..clear()
        ..addAll(restoredTransactions);
      _sequence = state['sequence'] as int;
      _progress.addAll({for (final p in restoredProgress) p.episodeId: p});
    } catch (_) {
      persistenceFailed =
          true; // A corrupt fictional file never grants API access.
    }
  }

  void _notify() {
    if (persistence != null) {
      final snapshot = <String, dynamic>{
        'version': 1,
        'user': user.toJson(),
        'sequence': _sequence,
        'transactions': _transactions.map((t) => t.toJson()).toList(),
        'progress': history
            .map((p) => {
                  'episode': p.episodeId,
                  'position': p.position.inMilliseconds,
                  'duration': p.duration.inMilliseconds,
                  'at': p.updatedAt.toIso8601String(),
                },)
            .toList(),
      };
      _writes = _writes
          .then((_) => persistence!.write(snapshot))
          .catchError((Object _) {
        persistenceFailed = true;
      });
    }
    _changes.add(null);
  }

  Future<void> flush() => _writes;
  final catalog = DemoCatalog();
  final _changes = StreamController<void>.broadcast(sync: true);
  final _transactions = <Transaction>[];
  final _progress = <String, WatchProgress>{};
  late AppUser user;
  int _sequence = 0;
  DateTime get now => clock().toUtc();

  List<Transaction> get transactions =>
      List.unmodifiable(_transactions.reversed);
  List<WatchProgress> get history => List.unmodifiable(
        _progress.values.toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
      );

  Stream<T> watch<T>(T Function() read) => Stream<T>.multi((controller) {
        final subscription =
            _changes.stream.listen((_) => controller.add(read()));
        controller.add(read());
        controller.onCancel = subscription.cancel;
      });

  Episode episode(String id) => catalog.episodes.firstWhere(
        (episode) => episode.id == id,
        orElse: () => throw StateError('Demo episode not found.'),
      );

  bool canPlay(String id) {
    final item = episode(id);
    return sequentialAccessFor(item, user, catalog.episodes) ==
        EpisodeAccessState.open;
  }

  void unlock(String id) {
    final item = episode(id);
    if (user.unlockedEpisodeIds.contains(id)) return;
    if (prerequisiteFor(item, user, catalog.episodes) != null) {
      throw StateError('EPISODE_PREREQUISITE_REQUIRED');
    }
    if (item.isVipLocked) {
      throw StateError('VIP access is unavailable in this demo.');
    }
    final cost = item.bonusUnlockCost;
    if (cost == null || cost <= 0) return;
    if (user.coins < cost) throw StateError('Not enough Demo Coins.');
    user = user.copyWith(
      coins: user.coins - cost,
      unlockedEpisodeIds: [...user.unlockedEpisodeIds, id],
    );
    _append(TxType.spend, -cost, 'demo:unlock:$id');
    _notify();
  }

  void claimDaily() {
    final last = user.lastDailyCheckIn;
    if (last != null && now.difference(last) < const Duration(hours: 20)) {
      throw StateError(
        'Demo daily reward already claimed. Try again after 20 hours.',
      );
    }
    user = user.copyWith(coins: user.coins + 5, lastDailyCheckIn: now);
    _append(TxType.dailyCheckIn, 5, 'demo:daily:${now.toIso8601String()}');
    _notify();
  }

  void claimReward() {
    user = user.copyWith(coins: user.coins + 12);
    _append(TxType.adReward, 12, 'demo:simulated:${++_sequence}');
    _notify();
  }

  void _append(TxType type, int delta, String reference) {
    _transactions.add(
      Transaction(
        id: 'demo-tx-${++_sequence}',
        userId: user.id,
        type: type,
        coinsDelta: delta,
        bonusDelta: 0,
        reference: reference,
        at: now,
      ),
    );
  }

  void save(String id, {required bool saved}) {
    if (!catalog.series.any((series) => series.id == id)) {
      throw StateError('Demo series not found.');
    }
    final favorites = user.favoriteSeriesIds.toSet();
    saved ? favorites.add(id) : favorites.remove(id);
    user = user.copyWith(favoriteSeriesIds: favorites.toList());
    _notify();
  }

  void setLiked(String id, {required bool liked}) {
    episode(id);
    final ids = user.likedEpisodeIds.toSet();
    liked ? ids.add(id) : ids.remove(id);
    user = user.copyWith(likedEpisodeIds: ids.toList());
    _notify();
  }

  void setFollowed(String id, {required bool followed}) {
    final ids = user.followedSeriesIds.toSet();
    followed ? ids.add(id) : ids.remove(id);
    user = user.copyWith(followedSeriesIds: ids.toList());
    _notify();
  }

  void record(WatchProgress progress) {
    if (!canPlay(progress.episodeId)) {
      throw StateError('Unlock this demo episode first.');
    }
    _progress[progress.episodeId] = progress;
    _notify();
  }

  Future<void> dispose() {
    if (persistence == null) return _changes.close();
    return flush().then((_) => _changes.close());
  }
}
