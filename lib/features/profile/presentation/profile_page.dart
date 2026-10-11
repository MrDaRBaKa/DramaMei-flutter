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
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/profile_notifier.dart';
import 'demo_watch_history.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(isLocalDemoProvider);
    final state = ref.watch(profileNotifierProvider);
    return Scaffold(
      appBar: AppBar(
        title: const LText('Profile'),
        actions: [
          IconButton(
            tooltip: context.t('Settings'),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: friendlyErrorFor(e),
          onRetry: () => ref.invalidate(profileNotifierProvider),
        ),
        data: (state) {
          final user = state.user;
          if (user == null) {
            return const EmptyState(
              title: 'Sign in to view profile',
              message: 'A world of stories awaits.',
              icon: Icons.person_outline,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Row(
                children: [
                  const BrandMark(size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          demo
                              ? context.t('Demo Guest')
                              : user.displayName ??
                                  context.t('Registered viewer'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          demo
                              ? context.t('Local wallet')
                              : context.t('Registered viewer'),
                          style: TextStyle(color: context.muted),
                        ),
                        const SizedBox(height: 5),
                        StatusPill(
                          demo ? 'Demo only' : 'Protected playback',
                          icon: Icons.verified_user_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SectionHeading('My account'),
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.toll_rounded, color: context.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.t(demo ? 'Demo Coins' : 'Total balance'),
                            style: TextStyle(color: context.muted),
                          ),
                        ),
                        Icon(
                          Icons.arrow_outward_rounded,
                          color: context.muted,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.n(user.coins + user.bonus),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    if (!demo) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 20,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LText('Paid Coins'),
                              Text(context.n(user.coins)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LText('Bonus Coins'),
                              Text(context.n(user.bonus)),
                            ],
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.push('/wallet'),
                        child: const LText('Wallet & Coins'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const PremiumCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _AccountRow(
                      'Earn Rewards',
                      Icons.card_giftcard_outlined,
                      '/rewards',
                    ),
                    _AccountRow(
                      'Watch history',
                      Icons.history_rounded,
                      '/history',
                    ),
                    _AccountRow(
                      'My List',
                      Icons.bookmark_outline_rounded,
                      '/my-list',
                    ),
                    _AccountRow(
                      'Settings',
                      Icons.settings_outlined,
                      '/settings',
                    ),
                  ],
                ),
              ),
              if (ref.watch(isLocalApiProvider)) ...[
                ListTile(
                  title: const LText('Account security'),
                  leading: const Icon(Icons.shield_outlined),
                  onTap: () => context.push('/account/security'),
                ),
                ListTile(
                  title: const LText('Subscriptions'),
                  leading: const Icon(Icons.workspace_premium_outlined),
                  onTap: () => context.push('/subscribe'),
                ),
              ],
              const SectionHeading('Watch history'),
              const DemoWatchHistory(showHeading: false),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  if (demo) {
                    context.go('/discover');
                    return;
                  }
                  try {
                    await ref.read(authGatewayProvider).signOut();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.t(friendlyErrorFor(e).message),
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: Icon(demo ? Icons.home_outlined : Icons.logout_rounded),
                label: LText(demo ? 'Back to Discover' : 'Sign out'),
              ),
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow(this.label, this.icon, this.route);
  final String label, route;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
        leading: Icon(icon, color: context.palette.primary),
        title: Text(
          context.t(label),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        trailing: Icon(
          Directionality.of(context) == TextDirection.rtl
              ? Icons.chevron_left_rounded
              : Icons.chevron_right_rounded,
        ),
        onTap: () => context.push(route),
      );
}
