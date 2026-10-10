// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

abstract class EpisodeEntitlementRepository {
  bool isUnlocked(String episodeId);
  Stream<Set<String>> watchUnlocked();
  Future<void> unlock(String episodeId);
}
