// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../entities/transaction.dart';

/// Commands intentionally do not accept a client-supplied credit amount.
abstract class WalletRepository {
  Future<void> claimDailyReward();
  Future<void> claimSimulatedReward();
  Stream<List<Transaction>> watchTransactions();
  Stream<int> watchBalance();
}
