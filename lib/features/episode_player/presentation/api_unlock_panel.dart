// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/api_unlock_quote.dart';

class ApiUnlockPanel extends ConsumerStatefulWidget {
  const ApiUnlockPanel({
    super.key,
    required this.episodeId,
    required this.onUnlocked,
  });
  final String episodeId;
  final VoidCallback onUnlocked;
  @override
  ConsumerState<ApiUnlockPanel> createState() => _ApiUnlockPanelState();
}

class _ApiUnlockPanelState extends ConsumerState<ApiUnlockPanel> {
  bool _busy = false;
  String? _error;
  @override
  Widget build(BuildContext context) {
    if (ref.watch(apiSessionProvider).currentUser == null) {
      return EmptyState(
        title: 'Sign in to unlock paid episodes',
        message: 'Free episodes are available to guests.',
        action: TextButton(
          onPressed: () => context.go('/login'),
          child: const LText('Sign in'),
        ),
      );
    }
    return ref.watch(apiUnlockQuoteProvider(widget.episodeId)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            title: 'API request unavailable',
            message: friendlyErrorFor(e).message,
            action: TextButton(
              onPressed: () =>
                  ref.invalidate(apiUnlockQuoteProvider(widget.episodeId)),
              child: const LText('Refresh price and wallet'),
            ),
          ),
          data: (quote) => Center(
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
                      const SizedBox(height: 12),
                      Text(
                        context
                            .t('{cost} Coins — Paid: {paid}, Bonus: {bonus}', {
                          'cost': quote.cost,
                          'paid': quote.paid,
                          'bonus': quote.bonus,
                        }),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t(
                          quote.acceptsBonus
                              ? 'Bonus Coins are used first.'
                              : 'This episode accepts Paid Coins only.',
                        ),
                        style: TextStyle(color: context.muted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            context.t(_error!),
                            style: TextStyle(
                              color: context.palette.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: _busy || quote.eligible < quote.cost
                            ? null
                            : () => _confirm(quote),
                        child: LText(
                          _busy ? 'Unlocking…' : 'Unlock episode',
                        ),
                      ),
                      if (quote.eligible < quote.cost)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            context.t(
                              'Insufficient eligible Coins. Rewards and purchases are disabled.',
                            ),
                            style: TextStyle(color: context.muted),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => ref.invalidate(
                                  apiUnlockQuoteProvider(
                                    widget.episodeId,
                                  ),
                                ),
                        child: const LText('Refresh price and wallet'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
  }

  Future<void> _confirm(ApiUnlockQuote quote) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('Confirm unlock'),
        content: Text(
          context.t(
              'Unlock for {cost} Coins? Paid: {paid}, Bonus: {bonus}. The current price and eligible balance are checked when you confirm.',
              {
                'cost': quote.cost,
                'paid': quote.paid,
                'bonus': quote.bonus,
              }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const LText('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiSessionProvider).unlock(widget.episodeId);
      if (mounted) widget.onUnlocked();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyErrorFor(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
