// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';

class DemoWatchHistory extends ConsumerWidget {
  const DemoWatchHistory({super.key, this.showHeading = true});
  final bool showHeading;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(watchHistoryProvider)
      .when(
        loading: () => const SizedBox.shrink(),
        error: (error, _) => Text(context.t(friendlyErrorFor(error).message)),
        data: (history) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeading)
              LText(
                ref.watch(isLocalApiProvider)
                    ? 'Watch history'
                    : 'Demo watch history',
              ),
            if (history.isEmpty)
              LText(
                'Play a free or unlocked episode to begin.',
                style: TextStyle(color: context.muted),
              ),
            for (final progress in history.take(10))
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(
                  ref.watch(isLocalApiProvider)
                      ? (ref
                              .watch(episodeTitleProvider(progress.episodeId))
                              .valueOrNull ??
                          progress.episodeId)
                      : context.t(ref
                              .watch(episodeTitleProvider(progress.episodeId))
                              .valueOrNull ??
                          progress.episodeId,),
                ),
                subtitle: Text(
                  '${context.t('{count}s', {
                        'count': progress.position.inSeconds,
                      })} / ${context.t('{count}s', {
                        'count': progress.duration.inSeconds,
                      })}',
                ),
                onTap: () async {
                  try {
                    final episode = await ref
                        .read(episodeRepositoryProvider)
                        .byId(progress.episodeId);
                    if (context.mounted) {
                      await context.push(
                        '/player/${episode.seriesId}/${episode.id}',
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text(context.t(friendlyErrorFor(error).message)),
                        ),
                      );
                    }
                  }
                },
              ),
          ],
        ),
      );
}
