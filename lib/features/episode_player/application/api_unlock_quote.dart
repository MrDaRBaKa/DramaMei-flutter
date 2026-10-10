// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../bootstrap/local_api_bootstrap.dart';

class ApiUnlockQuote {
  const ApiUnlockQuote(this.cost, this.paid, this.bonus, this.acceptsBonus);
  final int cost, paid, bonus;
  final bool acceptsBonus;
  int get eligible => paid + (acceptsBonus ? bonus : 0);
}

final apiUnlockQuoteProvider =
    FutureProvider.autoDispose.family<ApiUnlockQuote, String>((ref, id) async {
  final session = ref.read(apiSessionProvider);
  final episode = await session.episodes.byId(id);
  await session.refresh();
  return ApiUnlockQuote(
    episode.bonusUnlockCost ?? 0,
    session.user!.coins,
    session.user!.bonus,
    session.episodes.acceptsBonus(id),
  );
});
