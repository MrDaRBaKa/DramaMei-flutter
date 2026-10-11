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

class ApiSubscriptionPage extends ConsumerStatefulWidget {
  const ApiSubscriptionPage({super.key});
  @override
  ConsumerState<ApiSubscriptionPage> createState() =>
      _ApiSubscriptionPageState();
}

class _ApiSubscriptionPageState extends ConsumerState<ApiSubscriptionPage> {
  late final Future<Map<String, dynamic>> _plans =
      ApiBusiness(ref.read(apiSessionProvider)).plans();
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserDocProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const BrandPageTitle('Subscriptions')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _plans,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                context.t(friendlyErrorFor(snapshot.error!).message),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final plans = (snapshot.data!['plans'] as List).map(apiMap);
          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              if (user?.isVip ?? false)
                NoticeCard(
                  title: 'VIP Membership',
                  message: context.t('Valid until {date}', {
                    'date': user!.vipExpiresAt
                            ?.toLocal()
                            .toString()
                            .split('.')
                            .first ??
                        '',
                  }),
                ),
              for (final plan in plans)
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan[context.strings.arabic ? 'name_ar' : 'name_en']
                            as String,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        '${context.n((plan['price_minor'] as int) / 100)} ${plan['currency']} / ${context.t('month')}',
                      ),
                      if (plan['all_paid_episodes'] == true)
                        const LText(
                          'All paid episodes while your subscription is valid.',
                        ),
                    ],
                  ),
                ),
              const NoticeCard(
                title: 'Not available yet',
                message:
                    'Payments are not configured. No charges or activation are possible.',
              ),
              if (ref.watch(apiSessionProvider).currentUser == null)
                FilledButton(
                  onPressed: () => context.go('/login'),
                  child: const LText('Sign in to subscribe'),
                ),
            ],
          );
        },
      ),
    );
  }
}
