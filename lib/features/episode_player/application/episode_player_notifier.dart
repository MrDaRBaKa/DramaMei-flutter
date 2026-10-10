// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/perf/trace.dart';
import '../../../core/providers.dart';
import '../../../data/local/playback_data_source.dart';
import '../../../domain/interfaces/watch_progress_repository.dart';
import 'episode_access.dart';
import '../../../domain/entities/episode.dart';

class EpisodePlayerState {
  const EpisodePlayerState({this.controller, this.episode, this.error});

  final BetterPlayerController? controller;
  final Episode? episode;
  final String? error;
}

class EpisodePlayerArgs {
  const EpisodePlayerArgs({
    required this.seriesId,
    required this.episodeId,
  });

  final String seriesId;
  final String episodeId;

  @override
  bool operator ==(Object other) {
    return other is EpisodePlayerArgs &&
        other.seriesId == seriesId &&
        other.episodeId == episodeId;
  }

  @override
  int get hashCode => Object.hash(seriesId, episodeId);
}

class EpisodePlayerNotifier extends AutoDisposeFamilyAsyncNotifier<
    EpisodePlayerState, EpisodePlayerArgs> {
  @override
  Future<EpisodePlayerState> build(EpisodePlayerArgs args) async {
    return withTrace('episode_play', () async {
      final episodeRepo = ref.read(episodeRepositoryProvider);
      final videoSource = ref.read(videoSourceProvider);
      final episode = await episodeRepo.byId(args.episodeId);

      if (episode.seriesId != args.seriesId) {
        throw StateError('Episode does not belong to this series.');
      }
      // Wallet refreshes must not tear down the quote/player and trigger another
      // refresh. Only ownership/VIP changes alter episode access.
      ref.watch(
        currentAppUserDocProvider.select(
          (value) => (
            value.valueOrNull?.isVip ?? false,
            value.valueOrNull?.unlockedEpisodeIds.join(',') ?? '',
          ),
        ),
      );
      final user = ref.read(currentAppUserDocProvider).valueOrNull;
      final episodes = await episodeRepo.bySeriesId(args.seriesId);
      if (sequentialAccessFor(episode, user, episodes) !=
          EpisodeAccessState.open) {
        return EpisodePlayerState(episode: episode);
      }
      final url = await videoSource.playableUrl(
        seriesId: args.seriesId,
        episodeId: args.episodeId,
        storagePath: episode.videoUrl,
      );

      final controller = BetterPlayerController(
        const BetterPlayerConfiguration(
          autoPlay: false,
          autoDispose: false,
          looping: false,
          aspectRatio: 9 / 16,
          fit: BoxFit.cover,
          controlsConfiguration: BetterPlayerControlsConfiguration(
            showControls: false,
          ),
        ),
      );
      var alive = true;
      ref.onDispose(() {
        alive = false;
        controller.dispose(forceDispose: true);
      });
      final history = await ref.read(watchHistoryProvider.future);
      if (!alive) return EpisodePlayerState(episode: episode);
      final previous =
          history.where((p) => p.episodeId == episode.id).firstOrNull;
      var restored = false;
      controller.addEventsListener((event) async {
        if (!alive || restored ||
            event.betterPlayerEventType != BetterPlayerEventType.initialized) {
          return;
        }
        final end = controller.videoPlayerController?.value.duration ??
            Duration(seconds: episode.durationSec);
        if (previous != null && previous.position < end) {
          await controller.seekTo(previous.position);
        }
        if (!alive) return;
        restored = true;
        await controller.play();
      });
      if (ref.read(isLocalDemoProvider)) {
        final progress = ref.read(watchProgressRepositoryProvider);
        var lastSecond = -1;
        controller.addEventsListener((event) {
          if (!alive || !restored) return;
          final position = event.parameters?['progress'] as Duration?;
          final duration = event.parameters?['duration'] as Duration?;
          if (position == null ||
              duration == null ||
              position.inSeconds == lastSecond) {
            return;
          }
          lastSecond = position.inSeconds;
          unawaited(
            progress.record(
              WatchProgress(
                episodeId: episode.id,
                position: position,
                duration: duration,
                updatedAt: DateTime.now().toUtc(),
              ),
            ),
          );
        });
      }
      try {
        await controller.setupDataSource(await playbackDataSource(url));
      } catch (_) {
        controller.dispose(forceDispose: true);
        rethrow;
      }
      if (!alive) return EpisodePlayerState(episode: episode);

      return EpisodePlayerState(controller: controller, episode: episode);
    });
  }
}

final episodePlayerNotifierProvider = AsyncNotifierProvider.autoDispose
    .family<EpisodePlayerNotifier, EpisodePlayerState, EpisodePlayerArgs>(
  EpisodePlayerNotifier.new,
);
