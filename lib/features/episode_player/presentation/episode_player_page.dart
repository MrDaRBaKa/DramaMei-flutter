// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

export 'fullscreen_episode_player_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../series_detail/application/series_detail_notifier.dart';
import '../application/episode_player_notifier.dart';
import '../application/episode_access.dart';
import 'episode_player_view.dart';
import 'api_unlock_panel.dart';

class LegacyEpisodePlayerPage extends ConsumerWidget {
  const LegacyEpisodePlayerPage({
    super.key,
    required this.seriesId,
    required this.episodeId,
  });
  final String seriesId, episodeId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = EpisodePlayerArgs(seriesId: seriesId, episodeId: episodeId);
    final async = ref.watch(episodePlayerNotifierProvider(args));
    final detail =
        ref.watch(seriesDetailNotifierProvider(seriesId)).valueOrNull;
    final episodes = detail?.episodes ?? [];
    final index = episodes.indexWhere((e) => e.id == episodeId);
    final episode = index < 0 ? async.valueOrNull?.episode : episodes[index];
    final demo = ref.watch(isLocalDemoProvider);
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    final title = ref.watch(episodeTitleProvider(episodeId)).valueOrNull ?? '';
    void select(String id) {
      async.valueOrNull?.controller?.pause();
      context.pushReplacement('/player/$seriesId/$id');
    }

    final player = async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        error: friendlyErrorFor(e),
        onRetry: () => ref.invalidate(episodePlayerNotifierProvider(args)),
      ),
      data: (state) {
        final item = state.episode;
        final access =
            item == null ? EpisodeAccessState.open : accessFor(item, user);
        if (access == EpisodeAccessState.vipRequired) {
          return const NoticeCard(
            title: 'This episode is VIP-only',
            message: 'Unavailable in this environment',
            icon: Icons.lock_outline,
          );
        }
        if (access == EpisodeAccessState.bonusRequired) {
          if (ref.watch(isLocalApiProvider)) {
            return ApiUnlockPanel(
              episodeId: item!.id,
              onUnlocked: () =>
                  ref.invalidate(episodePlayerNotifierProvider(args)),
            );
          }
          return _DemoUnlock(
            cost: item!.bonusUnlockCost!,
            balance: user?.coins ?? 0,
            onUnlock: () async {
              try {
                await ref.read(rewardGatewayProvider).unlockEpisode(item.id);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.t(friendlyErrorFor(e).message)),
                    ),
                  );
                }
              }
            },
          );
        }
        if (state.controller == null) {
          return const LoadingView();
        }
        return ColoredBox(
          color: Colors.black,
          child: EpisodePlayerView(
            controller: state.controller!,
            disposeController: false,
          ),
        );
      },
    );
    final caption = episode == null
        ? title
        : '${context.t('EP.{number}', {
                'number': episode.order,
              })} - ${demo ? context.t(title) : title}';
    final selector = Container(
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border(top: BorderSide(color: context.palette.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('Choose an episode'),
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ),
              TextButton(
                onPressed:
                    index > 0 ? () => select(episodes[index - 1].id) : null,
                child: const LText('Previous'),
              ),
              TextButton(
                onPressed: index >= 0 && index < episodes.length - 1
                    ? () => select(episodes[index + 1].id)
                    : null,
                child: const LText('Next'),
              ),
            ],
          ),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: episodes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final e = episodes[i];
                final open = accessFor(e, user) == EpisodeAccessState.open;
                return Semantics(
                  label: context.t('EP.{number}', {'number': e.order}),
                  button: true,
                  child: Material(
                    color: e.id == episodeId
                        ? context.palette.primary.withValues(alpha: .13)
                        : Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => select(e.id),
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 54,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              context.n(e.order),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: e.id == episodeId
                                    ? context.palette.primary
                                    : null,
                              ),
                            ),
                            if (!open)
                              Icon(
                                Icons.lock_outline,
                                size: 12,
                                color: context.gold,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/series/$seriesId');
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              demo
                  ? context.t(detail?.series?.title ?? 'Episode player')
                  : detail?.series?.title ?? context.t('Episode player'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              episode == null
                  ? context.t('Episode player')
                  : context.t('EP.{number}', {'number': episode.order}),
              style: TextStyle(fontSize: 12, color: context.muted),
            ),
          ],
        ),
      ),
      body: Column(children: [Expanded(child: player), selector]),
    );
  }
}

class _DemoUnlock extends StatelessWidget {
  const _DemoUnlock({
    required this.cost,
    required this.balance,
    required this.onUnlock,
  });
  final int cost, balance;
  final Future<void> Function() onUnlock;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: PremiumCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 44,
                    color: context.gold,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.t('Unlock this episode'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.t(
                      '{cost} Demo Coins - Your balance: {balance}',
                      {'cost': cost, 'balance': balance},
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: balance < cost
                        ? () => context.go('/rewards')
                        : onUnlock,
                    icon: Icon(
                      balance < cost
                          ? Icons.card_giftcard_outlined
                          : Icons.lock_open_rounded,
                    ),
                    label: LText(
                      balance < cost ? 'Earn Demo Coins' : 'Unlock episode',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
