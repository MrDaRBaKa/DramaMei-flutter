// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

abstract class SocialActionsGateway {
  Future<void> setEpisodeLiked({
    required String episodeId,
    required bool liked,
  });

  Future<void> setSeriesSaved({
    required String seriesId,
    required bool saved,
  });

  Future<void> recordEpisodeShare({required String episodeId});

  Future<void> setSeriesFollowed({
    required String seriesId,
    required bool followed,
  });
}
