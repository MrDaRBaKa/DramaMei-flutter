// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import '../../domain/entities/category.dart';
import '../../domain/entities/series.dart';

abstract class SeriesRepository {
  Future<List<Series>> forYou({int limit = 20});
  Future<List<Series>> byCategory(Category category, {int limit = 20});
  Future<Series> byId(String id);
}
