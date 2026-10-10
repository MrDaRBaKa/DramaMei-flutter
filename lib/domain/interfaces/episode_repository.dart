// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/episode.dart';

abstract class EpisodeRepository {
  Future<List<Episode>> bySeriesId(String seriesId);
  Future<Episode> byId(String id);
}
