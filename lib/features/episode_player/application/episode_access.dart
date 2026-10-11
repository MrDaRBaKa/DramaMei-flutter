// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../../domain/entities/episode.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/interfaces/watch_progress_repository.dart';

enum EpisodeAccessState {
  open,
  vipRequired,
  bonusRequired,
  prerequisiteRequired
}

/// UI guidance only. API requests always receive independent server enforcement.
Episode? prerequisiteFor(
  Episode target,
  AppUser? user,
  List<Episode> episodes,
) {
  if ((!target.isVipLocked && !target.canUnlockWithBonus) ||
      activeVip(user) ||
      (user?.unlockedEpisodeIds.contains(target.id) ?? false)) {
    return null;
  }
  final earlier = episodes
      .where(
        (e) =>
            e.seriesId == target.seriesId &&
            e.order < target.order &&
            (e.canUnlockWithBonus || e.isVipLocked) &&
            !(user?.unlockedEpisodeIds.contains(e.id) ?? false),
      )
      .toList()
    ..sort((a, b) => a.order.compareTo(b.order));
  return earlier.isEmpty ? null : earlier.first;
}

EpisodeAccessState sequentialAccessFor(
  Episode episode,
  AppUser? user,
  List<Episode> episodes,
) {
  if (user?.unlockedEpisodeIds.contains(episode.id) ?? false) {
    return EpisodeAccessState.open;
  }
  if (prerequisiteFor(episode, user, episodes) != null) {
    return EpisodeAccessState.prerequisiteRequired;
  }
  return accessFor(episode, user);
}

WatchProgress? resumeFor(
  List<Episode> episodes,
  List<WatchProgress> history,
  AppUser? user,
) {
  final eligible = history
      .where(
        (p) =>
            p.position > Duration.zero &&
            episodes.any(
              (e) =>
                  e.id == p.episodeId &&
                  sequentialAccessFor(e, user, episodes) ==
                      EpisodeAccessState.open,
            ),
      )
      .toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return eligible.isEmpty ? null : eligible.first;
}

bool activeVip(AppUser? user) =>
    (user?.isVip ?? false) &&
    (user!.vipExpiresAt == null ||
        user.vipExpiresAt!.isAfter(DateTime.now().toUtc()));

EpisodeAccessState accessFor(Episode episode, AppUser? user) {
  if (user?.unlockedEpisodeIds.contains(episode.id) ?? false) {
    return EpisodeAccessState.open;
  }
  if (activeVip(user)) return EpisodeAccessState.open;
  if (episode.isVipLocked) {
    return EpisodeAccessState.vipRequired;
  }
  if (episode.canUnlockWithBonus &&
      !(user?.unlockedEpisodeIds.contains(episode.id) ?? false)) {
    return EpisodeAccessState.bonusRequired;
  }
  return EpisodeAccessState.open;
}
