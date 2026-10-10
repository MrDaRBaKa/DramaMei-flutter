// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../data/api/api_catalog.dart';
import '../../../data/api/api_client.dart';
import '../../../domain/entities/series.dart';

class ApiCatalogState {
  const ApiCatalogState({
    required this.categories,
    required this.page,
    this.category,
  });
  final List<ApiCategory> categories;
  final ApiPage<Series> page;
  final String? category;
}

class ApiCatalogNotifier extends AutoDisposeAsyncNotifier<ApiCatalogState> {
  ApiCancellation? _request;
  int _generation = 0;
  @override
  Future<ApiCatalogState> build() async {
    ref.onDispose(() => _request?.cancel());
    final repository = ref.read(apiSeriesProvider);
    final categories = await repository.categories();
    return ApiCatalogState(
      categories: categories,
      page: await repository.listPage(),
    );
  }

  Future<void> load({String? category, bool more = false}) async {
    final prior = state.valueOrNull;
    if (prior == null) return;
    final generation = ++_generation;
    _request?.cancel();
    final request = _request = ApiCancellation();
    state = const AsyncLoading<ApiCatalogState>().copyWithPrevious(state);
    try {
      final next = await ref.read(apiSeriesProvider).listPage(
            category: category,
            page: more ? prior.page.page + 1 : 1,
            cancellation: request,
          );
      if (generation != _generation || request.cancelled) return;
      state = AsyncData(
        ApiCatalogState(
          categories: prior.categories,
          category: category,
          page: ApiPage(
            more ? [...prior.page.items, ...next.items] : next.items,
            next.page,
            next.lastPage,
          ),
        ),
      );
    } catch (e, st) {
      if (generation == _generation && !request.cancelled) {
        state = AsyncError(e, st);
      }
    }
  }
}

final apiCatalogNotifierProvider =
    AsyncNotifierProvider.autoDispose<ApiCatalogNotifier, ApiCatalogState>(
  ApiCatalogNotifier.new,
);
