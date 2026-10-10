// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/interfaces/promotional_reel_repository.dart';
import 'demo_catalog.dart';

class DemoPromotionalReels implements PromotionalReelRepository {
  DemoPromotionalReels(this.catalog);
  final DemoCatalog catalog;
  @override
  Future<List<PromotionalReel>> list() async => catalog.series
      .map((s) => PromotionalReel(
          id: 'promo-${s.id}',
          seriesId: s.id,
          title: s.title,
          description: s.description,
          coverUrl: s.coverUrl,),)
      .toList();
  @override
  Future<String> playback(PromotionalReel reel) async {
    if (!(await list()).any((p) => p.id == reel.id)) {
      throw StateError('Unknown fictional trailer');
    }
    return 'asset://assets/demo/demo_test.mp4'; // Reuse existing synthetic footage.
  }
}
