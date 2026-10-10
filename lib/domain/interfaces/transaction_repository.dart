// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/transaction.dart';

abstract class TransactionRepository {
  Stream<List<Transaction>> watchForUser(String userId, {int limit = 50});
}
