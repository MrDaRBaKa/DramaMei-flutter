// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/episode.dart';
import '../../../shared/widgets/catalog_image.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/save_series_button.dart';
import '../../series_detail/application/series_detail_notifier.dart';
import '../application/episode_player_notifier.dart';
import '../application/episode_access.dart';
import 'episode_player_view.dart';
import 'api_unlock_panel.dart';
import 'immersive_player_scope.dart';

class EpisodePlayerPage extends ConsumerStatefulWidget {
  const EpisodePlayerPage(
      {super.key, required this.seriesId, required this.episodeId,});
  final String seriesId, episodeId;
  @override
  ConsumerState<EpisodePlayerPage> createState() => _EpisodePlayerPageState();
}

class _EpisodePlayerPageState extends ConsumerState<EpisodePlayerPage> {
  bool _controls = true;
  BoxFit _fit = BoxFit.cover;
  Timer? _hide;
  BetterPlayerController? _attached;
  void _autoHide() {
    _hide?.cancel();
    if (_attached?.isPlaying() == true) {
      _hide = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _controls = false);
      });
    }
  }

  void _event(BetterPlayerEvent event) {
    if (!mounted) return;
    if (event.betterPlayerEventType == BetterPlayerEventType.play) _autoHide();
    if (event.betterPlayerEventType == BetterPlayerEventType.pause ||
        event.betterPlayerEventType == BetterPlayerEventType.finished) {
      _hide?.cancel();
      setState(() => _controls = true);
    }
  }

  void _attach(BetterPlayerController? controller) {
    if (identical(controller, _attached)) return;
    _attached?.removeEventsListener(_event);
    _attached = controller;
    controller?.addEventsListener(_event);
    _autoHide();
  }

  void _select(String id) {
    _attached?.pause();
    context.pushReplacement('/player/${widget.seriesId}/$id');
  }

  void _close() {
    _attached?.pause();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/series/${widget.seriesId}');
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    _attached?.removeEventsListener(_event);
    super.dispose();
  }

  Future<void> _selector(List<Episode> episodes) async {
    _hide?.cancel();
    final user = ref.read(currentAppUserDocProvider).valueOrNull;
    final selected = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LText('Choose an episode',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w700,),),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight:
                                  MediaQuery.sizeOf(context).height * .55,),
                          child: SingleChildScrollView(
                              child:
                                  Wrap(spacing: 10, runSpacing: 10, children: [
                            for (final e in episodes)
                              SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: OutlinedButton(
                                      key:
                                          ValueKey('select-episode-${e.order}'),
                                      style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          backgroundColor:
                                              e.id == widget.episodeId
                                                  ? context.palette.primary
                                                      .withValues(alpha: .14)
                                                  : null,),
                                      onPressed: () =>
                                          Navigator.pop(context, e.id),
                                      child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(context.n(e.order)),
                                            if (sequentialAccessFor(
                                                    e, user, episodes,) !=
                                                EpisodeAccessState.open)
                                              Icon(Icons.lock_outline,
                                                  size: 13, color: context.gold,),
                                          ],),),),
                          ],),),),
                    ],),),),);
    if (!mounted) return;
    if (selected != null) {
      _select(selected);
    } else {
      _autoHide();
    }
  }

  Widget _locked(
      Episode? episode, List<Episode> episodes, EpisodePlayerArgs args,) {
    if (episode == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    final prior = prerequisiteFor(episode, user, episodes);
    final api = ref.watch(isLocalApiProvider);
    if (api && episode.bonusUnlockCost != null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (prior != null)
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Text(
                  context.t(
                      'Unlock EP.{number} first. No Coins have been deducted.',
                      {'number': prior.order},),
                  textAlign: TextAlign.center,),),
        ApiUnlockPanel(
            key: ValueKey(episode.id),
            episodeId: episode.id,
            onUnlocked: () =>
                ref.invalidate(episodePlayerNotifierProvider(args)),),
        if (prior != null)
          TextButton(
              onPressed: () => _select(prior.id),
              child: const LText('Go to prerequisite'),),
      ],);
    }
    final cost = episode.bonusUnlockCost ?? 0;
    return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline_rounded, color: context.gold, size: 38),
          const SizedBox(height: 12),
          LText(
              prior == null
                  ? 'Unlock this episode'
                  : 'Continue in episode order',
              style:
                  const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),),
          const SizedBox(height: 10),
          Text(
              prior == null
                  ? context.t('{cost} Demo Coins - Your balance: {balance}',
                      {'cost': cost, 'balance': user?.coins ?? 0},)
                  : context.t(
                      'Unlock EP.{number} first. No Coins have been deducted.',
                      {'number': prior.order},),
              textAlign: TextAlign.center,),
          const SizedBox(height: 18),
          FilledButton.icon(
              onPressed: prior != null
                  ? () => _select(prior.id)
                  : episode.isVipLocked
                      ? null
                      : (user?.coins ?? 0) < cost
                          ? () => context.go('/rewards')
                          : () async {
                              try {
                                await ref
                                    .read(rewardGatewayProvider)
                                    .unlockEpisode(episode.id);
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(context.t(
                                              friendlyErrorFor(e).message,),),),);
                                }
                              }
                            },
              icon: const Icon(Icons.lock_open_rounded),
              label: LText(prior != null
                  ? 'Go to prerequisite'
                  : (user?.coins ?? 0) < cost
                      ? 'Earn Demo Coins'
                      : 'Unlock episode',),),
        ],),);
  }

  @override
  Widget build(BuildContext context) {
    final seriesId = widget.seriesId, episodeId = widget.episodeId;
    final args = EpisodePlayerArgs(seriesId: seriesId, episodeId: episodeId);
    final async = ref.watch(episodePlayerNotifierProvider(args));
    final detail =
        ref.watch(seriesDetailNotifierProvider(seriesId)).valueOrNull;
    final episodes = detail?.episodes ?? <Episode>[];
    final index = episodes.indexWhere((e) => e.id == episodeId);
    final episode = index < 0 ? async.valueOrNull?.episode : episodes[index];
    final demo = ref.watch(isLocalDemoProvider);
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    final title = ref.watch(episodeTitleProvider(episodeId)).valueOrNull ?? '';
    final controller = async.valueOrNull?.controller;
    _attach(controller);
    final show = _controls || controller == null;
    final caption = episode == null
        ? context.t('Episode player')
        : context.t('EP.{number}', {'number': episode.order});
    final sheet = async.when(
        loading: () => const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),),
        error: (e, _) => ErrorView(
            error: friendlyErrorFor(e),
            onRetry: () => ref.invalidate(episodePlayerNotifierProvider(args)),),
        data: (_) => controller == null
            ? _locked(episode, episodes, args)
            : const SizedBox.shrink(),);
    return ImmersivePlayerScope(
        child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
                key: const ValueKey('immersive-player'),
                fit: StackFit.expand,
                children: [
                  if (controller == null) ...[
                    CatalogImage(
                        url: detail?.series?.coverUrl ??
                            episode?.thumbnailUrl ??
                            '',
                        fit: BoxFit.cover,),
                    const DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                          Color(0xB3000000),
                          Color(0x33000000),
                          Color(0xCC000000),
                        ],),),),
                  ] else
                    EpisodePlayerView(
                        controller: controller,
                        disposeController: false,
                        fit: _fit,
                        onTap: () {
                          setState(() => _controls = !_controls);
                          if (_controls) {
                            _autoHide();
                          } else {
                            _hide?.cancel();
                          }
                        },),
                  if (show) ...[
                    const IgnorePointer(
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: [
                          0,
                          .25,
                          .6,
                          1,
                        ],
                                    colors: [
                          Color(0xAA000000),
                          Colors.transparent,
                          Colors.transparent,
                          Color(0xDD000000),
                        ],),),),),
                    SafeArea(
                        minimum: const EdgeInsets.all(14),
                        child: Column(children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                IconButton(
                                    key: const ValueKey('player-close'),
                                    tooltip: context.t('Back'),
                                    onPressed: _close,
                                    icon: const Icon(Icons.arrow_back_rounded,
                                        color: Colors.white,),),
                                const SizedBox(width: 6),
                                Expanded(
                                    child: Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                  demo
                                                      ? context.t(detail
                                                              ?.series?.title ??
                                                          'Episode player',)
                                                      : detail?.series?.title ??
                                                          context.t(
                                                              'Episode player',),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.w700,),),
                                              const SizedBox(height: 4),
                                              Text(
                                                  '$caption${title.isEmpty ? '' : ' آ· ${demo ? context.t(title) : title}'}',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 12,),),
                                              if (demo)
                                                Text(
                                                    context.t(
                                                        'Local demo · no real money',),
                                                    style: const TextStyle(
                                                        color:
                                                            Color(0xFFFFD77D),
                                                        fontSize: 10,),),
                                            ],),),),
                                if (controller != null)
                                  IconButton(
                                      key: const ValueKey('player-fit'),
                                      tooltip: context.t(_fit == BoxFit.cover
                                          ? 'Fit video'
                                          : 'Fill screen',),
                                      onPressed: () {
                                        setState(() => _fit =
                                            _fit == BoxFit.cover
                                                ? BoxFit.contain
                                                : BoxFit.cover,);
                                        _autoHide();
                                      },
                                      icon: const Icon(Icons.fit_screen_rounded,
                                          color: Colors.white,),),
                              ],),
                          const Spacer(),
                          if (controller == null)
                            ConstrainedBox(
                                constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height *
                                            .62,),
                                child: SingleChildScrollView(
                                    child: Material(
                                        color: context.palette.surface,
                                        borderRadius: BorderRadius.circular(24),
                                        clipBehavior: Clip.antiAlias,
                                        child: sheet,),),),
                          if (controller != null)
                            _PlaybackTimeline(
                                controller: controller,
                                onInteract: () {
                                  setState(() => _controls = true);
                                  _autoHide();
                                },),
                          const SizedBox(height: 12),
                          Row(children: [
                            _OverlayButton(
                                label: context.t('Previous'),
                                icon: Icons.skip_previous_rounded,
                                onPressed: index > 0
                                    ? () => _select(episodes[index - 1].id)
                                    : null,),
                            Expanded(
                                child: OutlinedButton.icon(
                                    key: const ValueKey('player-episodes'),
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: Colors.white30,),),
                                    onPressed: () => _selector(episodes),
                                    icon: const Icon(Icons.grid_view_rounded,
                                        size: 18,),
                                    label: const LText('Episodes'),),),
                            _OverlayButton(
                                label: context.t('Next'),
                                icon: Icons.skip_next_rounded,
                                onPressed:
                                    index >= 0 && index < episodes.length - 1
                                        ? () => _select(episodes[index + 1].id)
                                        : null,),
                            _OverlayButton(
                                label: context.t(user?.favoriteSeriesIds
                                            .contains(seriesId) ==
                                        true
                                    ? 'Saved'
                                    : 'Save',),
                                icon: user?.favoriteSeriesIds
                                            .contains(seriesId) ==
                                        true
                                    ? Icons.bookmark
                                    : Icons.bookmark_outline,
                                onPressed: () => toggleSeriesSaved(
                                    context: context,
                                    ref: ref,
                                    seriesId: seriesId,
                                    user: user,
                                    isSaved: user?.favoriteSeriesIds
                                            .contains(seriesId) ??
                                        false,),),
                          ],),
                        ],),),
                    if (controller != null)
                      Center(
                          child: IconButton.filledTonal(
                              key: const ValueKey('player-play-pause'),
                              iconSize: 46,
                              tooltip: context.t(controller.isPlaying() == true
                                  ? 'Pause'
                                  : 'Play',),
                              style: IconButton.styleFrom(
                                  backgroundColor: Colors.black45,
                                  foregroundColor: Colors.white,),
                              onPressed: () async {
                                if (controller.isPlaying() == true) {
                                  await controller.pause();
                                } else {
                                  await controller.play();
                                }
                                if (mounted) {
                                  setState(() => _controls = true);
                                  _autoHide();
                                }
                              },
                              icon: Icon(controller.isPlaying() == true
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,),),),
                  ],
                ],),),);
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton(
      {required this.label, required this.icon, required this.onPressed,});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon),
      color: Colors.white,
      disabledColor: Colors.white30,);
}

class _PlaybackTimeline extends StatelessWidget {
  const _PlaybackTimeline({required this.controller, required this.onInteract});
  final BetterPlayerController controller;
  final VoidCallback onInteract;
  String _time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final video = controller.videoPlayerController;
    if (video == null) return const SizedBox.shrink();
    return ValueListenableBuilder(
        valueListenable: video,
        builder: (context, value, _) {
          final max = (value.duration?.inMilliseconds ?? 0).toDouble();
          final position =
              value.position.inMilliseconds.toDouble().clamp(0.0, max);
          return Column(children: [
            Slider(
                key: const ValueKey('player-progress'),
                min: 0,
                max: max > 0 ? max : 1,
                value: position,
                onChanged: max > 0
                    ? (v) {
                        onInteract();
                        controller.seekTo(Duration(milliseconds: v.round()));
                      }
                    : null,),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(context.n(_time(value.position)),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),),
              Text(context.n(_time(value.duration ?? Duration.zero)),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),),
            ],),
          ],);
        },);
  }
}
