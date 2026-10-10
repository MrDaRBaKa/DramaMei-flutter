// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

abstract class FavoritesRepository {
  Stream<List<String>> watchFavorites();
  Future<void> setSaved(String seriesId, {required bool saved});
}
