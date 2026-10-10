// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

class WatchProgress {
  const WatchProgress({
    required this.episodeId,
    required this.position,
    required this.duration,
    required this.updatedAt,
  });

  final String episodeId;
  final Duration position;
  final Duration duration;
  final DateTime updatedAt;
}

abstract class WatchProgressRepository {
  Stream<List<WatchProgress>> watchHistory();
  Future<void> record(WatchProgress progress);
}
