// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/error/friendly_error.dart';
import '../../../data/local/playback_data_source.dart';
import '../../../domain/interfaces/promotional_reel_repository.dart';
import '../../../shared/widgets/catalog_image.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../episode_player/presentation/episode_player_view.dart';

/// Public trailer flow. It never constructs episode/unlock/wallet controllers.
class PromotionalReelsPage extends ConsumerStatefulWidget {
  const PromotionalReelsPage({super.key});
  @override
  ConsumerState<PromotionalReelsPage> createState() =>
      _PromotionalReelsPageState();
}

class _PromotionalReelsPageState extends ConsumerState<PromotionalReelsPage> {
  int _current = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: ref.watch(promotionalReelsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorView(
                error: friendlyErrorFor(e),
                onRetry: () => ref.invalidate(promotionalReelsProvider),
              ),
              data: (reels) => reels.isEmpty
                  ? const EmptyState(
                      title: 'Promotional Reels',
                      message: 'No trailers published yet.',
                    )
                  : PageView.builder(
                      scrollDirection: Axis.vertical,
                      itemCount: reels.length,
                      onPageChanged: (index) =>
                          setState(() => _current = index),
                      itemBuilder: (_, i) => _ReelView(
                        key: ValueKey(reels[i].id),
                        reel: reels[i],
                        active: i == _current,
                      ),
                    ),
            ),
      );
}

class _ReelView extends ConsumerStatefulWidget {
  const _ReelView({super.key, required this.reel, required this.active});
  final PromotionalReel reel;
  final bool active;
  @override
  ConsumerState<_ReelView> createState() => _ReelViewState();
}

class _ReelViewState extends ConsumerState<_ReelView> {
  BetterPlayerController? _controller;
  Object? _error;
  bool _alive = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    BetterPlayerController? pending;
    try {
      final url = await ref
          .read(promotionalReelRepositoryProvider)
          .playback(widget.reel);
      if (!_alive) return;
      pending = BetterPlayerController(
        const BetterPlayerConfiguration(
          autoPlay: false,
          autoDispose: false,
          looping: true,
          fit: BoxFit.cover,
          controlsConfiguration:
              BetterPlayerControlsConfiguration(showControls: false),
        ),
      );
      await pending.setupDataSource(await playbackDataSource(url));
      if (!_alive) {
        pending.dispose(forceDispose: true);
        return;
      }
      setState(() => _controller = pending);
      if (widget.active) await pending.play();
    } catch (e) {
      pending?.dispose(forceDispose: true);
      if (_alive) setState(() => _error = e);
    }
  }

  @override
  void didUpdateWidget(covariant _ReelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active) {
      _controller?.play();
    } else {
      _controller?.pause();
    }
  }

  @override
  void dispose() {
    _alive = false;
    _controller?.dispose(forceDispose: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(isLocalDemoProvider);
    final reel = widget.reel;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            Theme.of(context).brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CatalogImage(url: reel.coverUrl, fit: BoxFit.cover),
          if (_controller != null)
            EpisodePlayerView(
                controller: _controller!, disposeController: false,),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x99000000),
                    Color(0x11000000),
                    Color(0xEE000000),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('Promotional Reels'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.t('Free trailer · No Coins required'),
                    style: const TextStyle(color: Color(0xFFFFD77D)),
                  ),
                  const Spacer(),
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LText(
                            'Media not configured',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.t(friendlyErrorFor(_error!).message),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    demo ? context.t(reel.title) : reel.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    demo ? context.t(reel.description) : reel.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('trailer-watch-series'),
                      onPressed: () {
                        _controller?.pause();
                        context.push('/series/${reel.seriesId}');
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const LText('Watch Series'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
