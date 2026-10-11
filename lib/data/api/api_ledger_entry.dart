// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

class ApiLedgerEntry {
  ApiLedgerEntry(Map<String, dynamic> row)
      : id = '${row['id']}',
        type = row['type'] as String,
        paidDelta = row['paid_delta'] as int,
        bonusDelta = row['bonus_delta'] as int,
        paidAfter = row['paid_balance_after'] as int?,
        bonusAfter = row['bonus_balance_after'] as int?;
  final String id, type;
  final int paidDelta, bonusDelta;
  final int? paidAfter, bonusAfter;
  String get title => switch (type) {
        'episode_unlock' => 'Episode unlocked',
        'development_credit' => 'Development fixture credit',
        'refund' => 'Refund',
        'task_reward' => 'Task reward',
        'ad_reward' => 'Rewarded ad',
        _ => 'Wallet transaction'
      };
  String get deltaLabel =>
      '${paidDelta > 0 ? '+' : ''}$paidDelta Paid / ${bonusDelta > 0 ? '+' : ''}$bonusDelta Bonus';
  String get balanceLabel => paidAfter == null || bonusAfter == null
      ? ''
      : 'After: $paidAfter Paid / $bonusAfter Bonus';
}
