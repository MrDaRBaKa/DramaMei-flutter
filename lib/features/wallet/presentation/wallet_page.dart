// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/providers.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../profile/application/profile_notifier.dart';
import '../../profile/presentation/transaction_presentation.dart';
import '../../../domain/entities/transaction.dart';

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(isLocalDemoProvider);
    final api = ref.watch(isLocalApiProvider);
    final async = ref.watch(profileNotifierProvider);
    return Scaffold(
      appBar: AppBar(
        title: const BrandPageTitle('Wallet'),
        actions: [
          if (api)
            IconButton(
              tooltip: context.t('Refresh wallet and profile'),
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () async {
                try {
                  await ref.read(apiSessionProvider).refresh();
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
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: friendlyErrorFor(e)),
        data: (state) {
          final user = state.user;
          if (user == null) {
            return const EmptyState(
              title: 'Sign in',
              message: 'Sign in to view profile',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF381A29), Color(0xFF151F32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFF705145)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.toll_rounded,
                          color: Color(0xFFF2CC76),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.t(demo ? 'Demo Coins' : 'Total balance'),
                            style: const TextStyle(color: Color(0xFFE3D9DB)),
                          ),
                        ),
                        const Icon(
                          Icons.shield_outlined,
                          color: Color(0xFFE3D9DB),
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.n(user.coins + user.bonus),
                      key: const ValueKey('wallet-total'),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.t(
                        demo
                            ? 'Local wallet'
                            : 'Server wallet and episode entitlements',
                      ),
                      style: const TextStyle(color: Color(0xFFD4CBD1)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _Balance(
                      demo ? 'Demo Coins' : 'Paid Coins',
                      user.coins,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _Balance('Bonus Coins', user.bonus)),
                ],
              ),
              const SizedBox(height: 20),
              const NoticeCard(
                title: 'Purchases & membership',
                message: 'Unavailable in this environment',
                icon: Icons.workspace_premium_outlined,
              ),
              SectionHeading(
                'Transaction history',
                trailing: StatusPill(context.n(state.transactions.length)),
              ),
              if (state.transactions.isEmpty)
                const NoticeCard(
                  title: 'No transactions yet',
                  message: 'Your wallet activity will appear here.',
                ),
              for (final tx in state.transactions)
                Builder(
                  builder: (context) {
                    final details = api
                        ? ref.read(apiSessionProvider).ledgerDetails[tx.id]
                        : null;
                    final title = details?.title ??
                        (demo && tx.type == TxType.refund
                            ? 'Demo starting Coins'
                            : demo && tx.type == TxType.adReward
                                ? 'Simulated reward'
                                : tx.friendlyTitle);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PremiumCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: context.palette.primary
                                        .withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    (tx.coinsDelta + tx.bonusDelta) < 0
                                        ? Icons.north_east
                                        : Icons.south_west,
                                    color: context.palette.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    context.t(title),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  context.n(
                                    (tx.coinsDelta + tx.bonusDelta) > 0
                                        ? '+${(tx.coinsDelta + tx.bonusDelta)}'
                                        : (tx.coinsDelta + tx.bonusDelta),
                                  ),
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    color: context.gold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              api
                                  ? context.t('{paid} Paid / {bonus} Bonus', {
                                      'paid': tx.coinsDelta,
                                      'bonus': tx.bonusDelta,
                                    })
                                  : context.t(
                                      '{count} Demo Coins',
                                      {'count': tx.coinsDelta},
                                    ),
                              style: TextStyle(
                                color: context.muted,
                                fontSize: 12,
                              ),
                            ),
                            if (details?.paidAfter != null &&
                                details?.bonusAfter != null)
                              Text(
                                context
                                    .t('After: {paid} Paid / {bonus} Bonus', {
                                  'paid': details!.paidAfter!,
                                  'bonus': details.bonusAfter!,
                                }),
                                style: TextStyle(
                                  color: context.muted,
                                  fontSize: 12,
                                ),
                              ),
                            Text(
                              MaterialLocalizations.of(context)
                                  .formatCompactDate(tx.at.toLocal()),
                              style: TextStyle(
                                color: context.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance(this.label, this.value);
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => PremiumCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.t(label),
              style: TextStyle(fontSize: 12, color: context.muted),
            ),
            const SizedBox(height: 8),
            Text(context.n(value),
                style: Theme.of(context).textTheme.headlineSmall,),
          ],
        ),
      );
}
