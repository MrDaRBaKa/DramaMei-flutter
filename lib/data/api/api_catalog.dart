// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/category.dart';
import '../../domain/entities/episode.dart';
import '../../domain/entities/series.dart';
import '../../domain/interfaces/episode_repository.dart';
import '../../domain/interfaces/episode_title_repository.dart';
import '../../domain/interfaces/series_repository.dart';
import 'api_client.dart';

class ApiCategory {
  ApiCategory(Map<String, dynamic> row)
      : slug = row['slug'] as String,
        name = row['name_en'] as String,
        arabic = row['name_ar'] as String?;
  final String slug;
  final String name;
  final String? arabic;
}

class ApiSeriesRepository implements SeriesRepository {
  ApiSeriesRepository(this.api);
  final ApiClient api;
  final Map<String, String> _categoryNames = {};
  final Map<String, String> _arabicCategories = {};
  final Map<String, String> _seriesCategories = {};
  String categoryLabel(String seriesId, {bool arabic = false}) {
    final slug = _seriesCategories[seriesId] ?? '';
    return (arabic ? _arabicCategories[slug] : null) ?? _categoryNames[slug] ?? slug;
  }

  Series parse(Map<String, dynamic> row) {
    _seriesCategories['${row['id']}'] = row['category'] as String? ?? '';
    final path = row['cover_path'] as String? ?? '';
    // Catalog images may only use this API origin's constrained public cover route.
    final cover = RegExp(r'^/?covers/[A-Za-z0-9]{20,80}\.(jpg|jpeg|png|webp)$')
            .hasMatch(path)
        ? api.config.origin.resolve(path).toString()
        : '';
    return Series(
      id: '${row['id']}',
      title: row['title'] as String,
      description: row['description'] as String? ?? '',
      coverUrl: cover,
      category: Category.fromId(row['category'] as String? ?? ''),
      episodeCount: row['episode_count'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  Future<List<ApiCategory>> categories() async {
    final rows = ((await api.request('GET', 'categories'))['data'] as List)
        .map((row) => ApiCategory(apiMap(row)))
        .toList();
    _categoryNames.addAll({for (final row in rows) row.slug: row.name});
    _arabicCategories.addAll({for (final row in rows) if(row.arabic?.isNotEmpty == true) row.slug: row.arabic!});
    return rows;
  }

  Future<ApiPage<Series>> listPage({
    String? category,
    int page = 1,
    int limit = 20,
    ApiCancellation? cancellation,
  }) =>
      api.page(
        'series',
        parse,
        page: page,
        perPage: limit.clamp(1, 50),
        query: {if (category != null) 'category': category},
        cancellation: cancellation,
      );
  @override
  Future<Series> byId(String id) async =>
      parse(apiMap((await api.request('GET', 'series/$id'))['data']));
  @override
  Future<List<Series>> forYou({int limit = 20}) async =>
      (await listPage(limit: limit)).items;
  @override
  Future<List<Series>> byCategory(Category category, {int limit = 20}) async =>
      (await listPage(
        category: [Category.forYou, Category.hot, Category.newReleases]
                .contains(category)
            ? null
            : category.id,
        limit: limit,
      ))
          .items;
}

class ApiEpisodeRepository
    implements EpisodeRepository, EpisodeTitleRepository {
  ApiEpisodeRepository(this.api);
  final ApiClient api;
  final Map<String, Map<String, dynamic>> _metadata = {};
  Episode parse(Map<String, dynamic> row) {
    final id = '${row['id']}';
    _metadata[id] = row;
    final cost = row['coin_price'] as int;
    return Episode(
      id: id,
      seriesId: '${row['series_id']}',
      order: row['number'] as int,
      videoUrl: '',
      thumbnailUrl: '',
      durationSec: row['duration_seconds'] as int,
      bonusUnlockCost: cost == 0 ? null : cost,
    );
  }

  bool acceptsBonus(String id) => _metadata[id]?['accepts_bonus'] == true;
  @override
  Future<List<Episode>> bySeriesId(String seriesId) async =>
      ((await api.request('GET', 'series/$seriesId/episodes'))['data'] as List)
          .map((row) => parse(apiMap(row)))
          .toList();
  @override
  Future<Episode> byId(String id) async =>
      parse(apiMap((await api.request('GET', 'episodes/$id'))['data']));
  @override
  Future<String> titleFor(String id) async {
    if (!_metadata.containsKey(id)) await byId(id);
    return _metadata[id]?['title'] as String? ?? '';
  }
}
