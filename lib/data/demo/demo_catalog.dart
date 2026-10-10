// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/category.dart';
import '../../domain/entities/episode.dart';
import '../../domain/entities/series.dart';

/// Original fictional stories. Artwork and test footage are generated locally.
class DemoCatalog {
  DemoCatalog() {
    series = [
      _series(
        'lantern',
        'The Last Lantern',
        'A young cartographer follows a light across a city that changes every night.',
        Category.adventure,
        'lantern.png',
      ),
      _series(
        'clock',
        'The Thirteenth Hour',
        'Two siblings discover a clock that gives their quiet town one extra hour.',
        Category.scary,
        'clock.png',
      ),
      _series(
        'letters',
        'Letters from Tomorrow',
        'An apprentice inventor receives five letters from her future self.',
        Category.anime,
        'letters.png',
      ),
    ];
    const titles = [
      [
        'A Light in the Fog',
        'The Moving Map',
        'Beyond the Bridge',
        'The Keeper',
        'A New Dawn',
      ],
      [
        'The Silent Clock',
        'A Missing Minute',
        'The Hidden Hour',
        'The Decision',
        'Time Returns',
      ],
      [
        'The First Letter',
        'An Unlikely Friend',
        'The Workshop',
        'A Different Future',
        'The Final Letter',
      ],
    ];
    episodeTitles = {
      for (var s = 0; s < series.length; s++)
        for (var order = 1; order <= 5; order++)
          '${series[s].id}_e$order': titles[s][order - 1],
    };
    episodes = [
      for (var s = 0; s < series.length; s++)
        for (var order = 1; order <= 5; order++)
          Episode(
            id: '${series[s].id}_e$order',
            seriesId: series[s].id,
            order: order,
            videoUrl: 'asset://assets/demo/demo_test.mp4',
            thumbnailUrl: series[s].coverUrl,
            durationSec: 12,
            bonusUnlockCost: order > 2 ? 30 : null,
          ),
    ];
  }

  late final List<Series> series;
  late final List<Episode> episodes;
  late final Map<String, String> episodeTitles;

  Series _series(
    String id,
    String title,
    String description,
    Category category,
    String cover,
  ) =>
      Series(
        id: id,
        title: title,
        description: description,
        coverUrl: 'asset://assets/demo/$cover',
        category: category,
        episodeCount: 5,
        totalDurationSec: 60,
        popularity: 100,
        createdAt: DateTime.utc(2026, 10, 8),
      );
}
