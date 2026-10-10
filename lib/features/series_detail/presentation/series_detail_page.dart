// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/providers.dart';
import '../../../domain/entities/episode.dart';
import '../../../shared/widgets/catalog_image.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../shared/widgets/save_series_button.dart';
import '../../episode_player/application/episode_access.dart';
import '../application/series_detail_notifier.dart';

class SeriesDetailPage extends ConsumerStatefulWidget {
  const SeriesDetailPage({super.key, required this.seriesId});
  final String seriesId;
  @override
  ConsumerState<SeriesDetailPage> createState() => _SeriesDetailPageState();
}

class _SeriesDetailPageState extends ConsumerState<SeriesDetailPage> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(seriesDetailNotifierProvider(widget.seriesId));
    final demo = ref.watch(isLocalDemoProvider);
    final api = ref.watch(isLocalApiProvider);
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    String content(String value) => demo ? context.t(value) : value;
    return Scaffold(
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: friendlyErrorFor(e),
          onRetry: () =>
              ref.invalidate(seriesDetailNotifierProvider(widget.seriesId)),
        ),
        data: (state) {
          final series = state.series;
          if (series == null) {
            return const EmptyState(
              title: 'Series not found',
              message: 'This content is unavailable or unpublished.',
            );
          }
          final resume = resumeFor(state.episodes,
              ref.watch(watchHistoryProvider).valueOrNull ?? [], user,);
          final watchEpisode = resume == null
              ? (state.episodes.isEmpty ? null : state.episodes.first)
              : state.episodes.firstWhere((e) => e.id == resume.episodeId);
          final background = Theme.of(context).scaffoldBackgroundColor;
          final category = api
              ? ref
                  .read(apiSeriesProvider)
                  .categoryLabel(series.id, arabic: context.strings.arabic)
              : context.t(series.category.displayName);
          void watch(Episode episode) =>
              context.push('/player/${series.id}/${episode.id}');
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(seriesDetailNotifierProvider(widget.seriesId));
              await ref
                  .read(seriesDetailNotifierProvider(widget.seriesId).future);
              ref.invalidate(episodeTitleProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: 330,
                  pinned: true,
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/discover');
                      }
                    },
                  ),
                  actions: [
                    IconButton(
                      tooltip: context.t('Settings'),
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => context.push('/settings'),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        CatalogImage(url: series.coverUrl, fit: BoxFit.cover),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                background.withValues(alpha: .35),
                                background.withValues(alpha: .05),
                                background,
                              ],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: 22,
                          end: 22,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StatusPill(
                                category,
                                icon: Icons.movie_filter_outlined,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                content(series.title),
                                style:
                                    Theme.of(context).textTheme.headlineLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.t(
                                  '{count} EP',
                                  {'count': state.episodes.length},
                                ),
                                style: TextStyle(color: context.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: FilledButton.icon(
                                onPressed: state.episodes.isEmpty
                                    ? null
                                    : () => watch(watchEpisode!),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: LText(resume == null
                                    ? 'Watch now'
                                    : 'Continue Watching',),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: SaveSeriesFilledButton(
                                seriesId: series.id,
                              ),
                            ),
                          ],
                        ),
                        if (resume != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                  context.t(
                                      'Resume EP.{number} at {seconds}s', {
                                    'number': watchEpisode!.order,
                                    'seconds': resume.position.inSeconds,
                                  }),
                                  key: const ValueKey('continue-position'),
                                  style: TextStyle(color: context.muted),),),
                        const SectionHeading('About this story'),
                        Text(
                          content(series.description),
                          maxLines: _expanded ? null : 3,
                          overflow: _expanded ? null : TextOverflow.ellipsis,
                          style: TextStyle(color: context.muted),
                        ),
                        if (series.description.length > 90)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () => setState(
                                () => _expanded = !_expanded,
                              ),
                              child: LText(
                                _expanded ? 'Read less' : 'Read more',
                              ),
                            ),
                          ),
                        SectionHeading(
                          'Episodes',
                          trailing: StatusPill(
                            context.t(
                              '{count} EP',
                              {'count': state.episodes.length},
                            ),
                          ),
                        ),
                        if (state.episodes.isEmpty)
                          const NoticeCard(
                            title: 'No episodes yet',
                            message: 'Episodes will appear when published.',
                          ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final episode in state.episodes)
                              _EpisodeNumber(
                                episode: episode,
                                open: sequentialAccessFor(
                                        episode, user, state.episodes,) ==
                                    EpisodeAccessState.open,
                                onTap: () => watch(episode),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverList.builder(
                    itemCount: state.episodes.length,
                    itemBuilder: (context, index) {
                      final episode = state.episodes[index];
                      final open =
                          sequentialAccessFor(episode, user, state.episodes) ==
                              EpisodeAccessState.open;
                      final title = ref
                              .watch(episodeTitleProvider(episode.id))
                              .valueOrNull ??
                          '';
                      final status = episode.bonusUnlockCost == null
                          ? 'Free'
                          : open
                              ? 'Unlocked'
                              : 'Locked';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PremiumCard(
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            leading: Container(
                              width: 46,
                              height: 52,
                              decoration: BoxDecoration(
                                color: context.palette.primary
                                    .withValues(alpha: .08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  context.n(episode.order),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ),
                            title: Text(
                              '${context.t('EP.{number}', {
                                    'number': episode.order,
                                  })}${title.isEmpty ? '' : ' - ${content(title)}'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                '${context.t('{count}s', {
                                      'count': episode.durationSec,
                                    })} آ· ${context.t(status)}${episode.bonusUnlockCost != null ? ' · ${context.t(demo ? '{count} Demo Coins' : '{count} Coins', {
                                        'count': episode.bonusUnlockCost!,
                                      })}' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.muted,
                                ),
                              ),
                            ),
                            trailing: Icon(
                              open
                                  ? Icons.play_circle_outline_rounded
                                  : Icons.lock_outline_rounded,
                              color:
                                  open ? context.palette.primary : context.gold,
                            ),
                            onTap: () => watch(episode),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 26)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EpisodeNumber extends StatelessWidget {
  const _EpisodeNumber({
    required this.episode,
    required this.open,
    required this.onTap,
  });
  final Episode episode;
  final bool open;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '${context.t('EP.{number}', {
              'number': episode.order,
            })}, ${context.t(open ? 'Unlocked' : 'Locked')}',
        child: SizedBox(
          width: 58,
          child: Material(
            color: open
                ? context.palette.primary.withValues(alpha: .09)
                : context.palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: open
                    ? context.palette.primary.withValues(alpha: .4)
                    : context.palette.outlineVariant,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  children: [
                    Text(
                      context.n(episode.order),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Icon(
                      open ? Icons.play_arrow_rounded : Icons.lock_outline,
                      size: 14,
                      color: open ? context.palette.primary : context.gold,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
