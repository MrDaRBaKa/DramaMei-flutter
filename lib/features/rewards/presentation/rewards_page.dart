// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/error/friendly_error.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/rewards_notifier.dart';

class RewardsPage extends ConsumerWidget {
  const RewardsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isLocalApiProvider)) {
      final user = ref.watch(currentAppUserDocProvider).valueOrNull;
      return Scaffold(
        appBar: AppBar(title: const BrandPageTitle('Rewards')),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              context.t('Coin & Rewards'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              context.t('Make time for your next story.'),
              style: TextStyle(color: context.muted),
            ),
            const SizedBox(height: 22),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LText('Bonus Coins'),
                  const SizedBox(height: 8),
                  Text(
                    context.n(user?.bonus ?? 0),
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ],
              ),
            ),
            const SectionHeading('Daily check-in system'),
            const NoticeCard(
              title: 'Not available yet',
              message: 'Real rewards require verified server approval.',
              icon: Icons.calendar_today_outlined,
            ),
            const SectionHeading('Task rewards'),
            const NoticeCard(
              title: 'Ad rewards',
              message: 'Unavailable in this environment',
              icon: Icons.play_circle_outline,
            ),
            const SizedBox(height: 12),
            const NoticeCard(
              title: 'Purchases & membership',
              message: 'Unavailable in this environment',
              icon: Icons.workspace_premium_outlined,
            ),
            const SizedBox(height: 16),
            Text(
              context.t(
                'Rewards, advertising and purchases are disabled in LOCAL_API.',
              ),
              style: TextStyle(color: context.muted),
            ),
          ],
        ),
      );
    }
    final async = ref.watch(rewardsNotifierProvider);
    return Scaffold(
      appBar: AppBar(title: const BrandPageTitle('Rewards')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: friendlyErrorFor(e)),
        data: (state) {
          if (state.user == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LText('Sign in to earn bonus'),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const LText('Sign in'),
                  ),
                ],
              ),
            );
          }
          final notifier = ref.read(rewardsNotifierProvider.notifier);
          final claimed = state.user?.lastDailyCheckIn != null &&
              DateTime.now()
                      .toUtc()
                      .difference(state.user!.lastDailyCheckIn!.toUtc()) <
                  const Duration(hours: 20);
          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Text(
                context.t('Coin & Rewards'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                context.t('Make time for your next story.'),
                style: TextStyle(color: context.muted),
              ),
              const SizedBox(height: 22),
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StatusPill(
                      'Demo only',
                      icon: Icons.science_outlined,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.t(
                        'Demo Coins: {balance}',
                        {'balance': state.user?.coins ?? 0},
                      ),
                      key: const ValueKey('demo-wallet-balance'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    const LText(
                      'DEMO ONLY - Coins have no monetary value. No real advertisements or purchases.',
                    ),
                  ],
                ),
              ),
              const SectionHeading('Daily check-in system'),
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          color: context.gold,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LText(
                                'Demo daily check-in',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              LText(
                                claimed
                                    ? 'Claimed today'
                                    : '+5 Demo Coins - 20-hour cooldown',
                                style: TextStyle(
                                  color: context.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: claimed ? null : notifier.claimDailyCheckIn,
                      child: const LText('Claim'),
                    ),
                  ],
                ),
              ),
              const SectionHeading('Task rewards'),
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          color: context.palette.primary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: LText(
                            'DEMO ONLY: simulated reward',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('+12 Demo Coins - no ad is requested'),
                      style: TextStyle(color: context.muted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed:
                          state.isWatchingAd ? null : notifier.watchAdForCoins,
                      child: const LText('Simulate'),
                    ),
                  ],
                ),
              ),
              if (state.error != null) ...[
                const SizedBox(height: 14),
                Text(
                  context.t(state.error!.replaceFirst('Bad state: ', '')),
                  style: TextStyle(color: context.palette.error),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                context.t(
                  'Locked demo episodes cost 30 Demo Coins. Profile shows the local transaction history.',
                ),
                style: TextStyle(color: context.muted),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
