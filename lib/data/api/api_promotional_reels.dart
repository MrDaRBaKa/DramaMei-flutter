// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/interfaces/promotional_reel_repository.dart';
import 'api_client.dart';

class ApiPromotionalReels implements PromotionalReelRepository {
  ApiPromotionalReels(this.api);
  final ApiClient api;
  @override
  Future<List<PromotionalReel>> list() async {
    final rows = await api.all('promotional-reels', authenticated: false);
    return rows.map((row) {
      final path = row['cover_path'] as String? ?? '';
      final cover =
          RegExp(r'^/?covers/[A-Za-z0-9]{20,80}\.(jpg|jpeg|png|webp)$')
                  .hasMatch(path)
              ? api.config.origin.resolve(path).toString()
              : '';
      return PromotionalReel(
          id: '${row['id']}',
          seriesId: '${row['series_id']}',
          title: row['title'] as String,
          description: row['description'] as String? ?? '',
          coverUrl: cover,);
    }).toList();
  }

  @override
  Future<String> playback(PromotionalReel reel) async {
    await api.request('POST', 'promotional-reels/${reel.id}/playback');
    // A future private promotional provider needs a separate signed-media contract.
    throw const ApiFailure('MEDIA_NOT_CONFIGURED', status: 503);
  }
}
