// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

String shortShareText({
  required String seriesTitle,
  required int episodeOrder,
  required String seriesId,
  required String episodeId,
  bool arabic = false,
}) {
  // A DramaMei sharing domain has not been approved. Share text only.
  return arabic
      ? 'شاهد $seriesTitle، الحلقة $episodeOrder على دراما مي'
      : 'Watch $seriesTitle EP.$episodeOrder on DramaMei';
}
