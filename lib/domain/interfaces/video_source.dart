// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

/// Provider-independent episode playback URL contract.
/// LOCAL_API authorization stays on Laravel; private media delivery is future work.
abstract class VideoSource {
  /// Returns a playable URL (with up-to-date auth token if applicable).
  Future<String> playableUrl({
    required String seriesId,
    required String episodeId,
    required String storagePath,
  });
}
