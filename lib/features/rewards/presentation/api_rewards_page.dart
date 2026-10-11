// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/error/friendly_error.dart';
import '../../../data/api/api_business.dart';
import '../../../data/api/api_client.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'task_description.dart';

class ApiRewardsPage extends ConsumerStatefulWidget {
  const ApiRewardsPage({super.key});
  @override
  ConsumerState<ApiRewardsPage> createState() => _ApiRewardsPageState();
}

class _ApiRewardsPageState extends ConsumerState<ApiRewardsPage> {
  Future<Map<String, dynamic>>? _request;
  bool _busy = false;
  ApiBusiness get business => ApiBusiness(ref.read(apiSessionProvider));
  String _taskSubtitle(Map<String, dynamic> task) {
    final lines = <String>[
      '${context.n(task['bonus_coins'] as int)} ${context.t('Bonus Coins')}',
      context.t(taskDescription(task), {'count': task['threshold'] as int? ?? 1}),
    ];
    if (task['kind'] == 'favorites_threshold' && task['progress'] is int) {
      lines.add('${context.n(task['progress'] as int)}/${context.n(task['threshold'] as int)}');
    }
    if (task['claimed'] != true && task['eligible'] != true) {
      lines.add(context.t('Complete the conditions to unlock this reward.'));
    }
    return lines.join('\n');
  }
  Future<void> _act(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t(friendlyErrorFor(e).message))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _request = business.rewards();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    if (ref.watch(apiSessionProvider).currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const BrandPageTitle('Rewards')),
        body: Center(
          child: TextButton(
            onPressed: () => context.go('/login'),
            child: const LText('Sign in to earn bonus'),
          ),
        ),
      );
    }
    _request ??= business.rewards();
    return Scaffold(
      appBar: AppBar(title: const BrandPageTitle('Rewards')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _request = business.rewards()),
                child: Text(
                  context.t(friendlyErrorFor(snapshot.error!).message),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          final tasks = (data['tasks'] as List).map(apiMap);
          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(apiSessionProvider).refresh();
              final pending = business.rewards();
              setState(() => _request = pending);
              await pending;
            },
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LText('Bonus Coins'),
                      Text(
                        context.n(user?.bonus ?? 0),
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ],
                  ),
                ),
                const SectionHeading('Ad rewards'),
                const LText(
                  'Coins are added only after server verification.',
                ),
                if (data['ads_enabled'] != true)
                  const NoticeCard(
                    title: 'Not available yet',
                    message: 'Rewarded advertisements are currently disabled.',
                  )
                else ...[
                  Text(
                    '${context.n(data['coins_per_ad'] as int)} ${context.t('Coins')} · ${context.n(data['verified_ads_today'] as int)}/${context.n(data['daily_ad_limit'] as int)}',
                  ),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _act(() async {
                              final verified = await business.watchAd();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.t(
                                        verified
                                            ? 'Reward verified'
                                            : 'Verification pending. Refresh your wallet later.',
                                      ),
                                    ),
                                  ),
                                );
                              }
                            }),
                    child: const LText('Watch ad'),
                  ),
                ],
                const SectionHeading('Task rewards'),
                const LText(
                  'Daily check-in renews each day. Other tasks are claimed once.',
                ),
                if (tasks.isEmpty)
                  const NoticeCard(
                    title: 'Not available yet',
                    message: 'No eligible tasks are enabled.',
                  ),
                for (final task in tasks)
                  PremiumCard(
                    child: ListTile(
                      title: Text(
                        task[context.strings.arabic ? 'title_ar' : 'title_en']
                            as String,
                      ),
                      subtitle: Text(_taskSubtitle(task)),
                      trailing: TextButton(
                        onPressed: !_busy &&
                                task['eligible'] == true &&
                                task['claimed'] != true
                            ? () => _act(
                                  () async {
                                    await business.claim(task['id'] as int);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(context.t('Reward verified')),
                                        ),
                                      );
                                    }
                                  },
                                )
                            : null,
                        child: LText(
                          task['claimed'] == true ? 'Claimed' : 'Claim reward',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
