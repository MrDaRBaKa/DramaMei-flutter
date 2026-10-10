// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

class PromotionalReel {
  const PromotionalReel(
      {required this.id,
      required this.seriesId,
      required this.title,
      required this.description,
      required this.coverUrl,});
  final String id, seriesId, title, description, coverUrl;
}

/// Deliberately has no wallet, price, VIP, entitlement or episode operation.
abstract class PromotionalReelRepository {
  Future<List<PromotionalReel>> list();
  Future<String> playback(PromotionalReel reel);
}
