// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../bootstrap/local_api_bootstrap.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/error/friendly_error.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/discover_notifier.dart';
import 'category_tabs.dart';
import 'api_catalog_view.dart';
import 'catalog_layout.dart';

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isLocalApiProvider)) return const ApiCatalogView();
    final async = ref.watch(discoverNotifierProvider);
    return Scaffold(
      appBar: AppBar(
        title: const BrandHeader(),
        actions: [
          IconButton(
            tooltip: context.t('Settings'),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: friendlyErrorFor(e),
          onRetry: () => ref.invalidate(discoverNotifierProvider),
        ),
        data: (state) => CatalogLayout(
          series: state.series,
          categories: CategoryTabs(
            current: state.currentCategory,
            onSelect: (c) =>
                ref.read(discoverNotifierProvider.notifier).selectCategory(c),
          ),
          refresh: () => ref
              .read(discoverNotifierProvider.notifier)
              .selectCategory(state.currentCategory),
          open: (s) => context.push('/series/${s.id}'),
        ),
      ),
    );
  }
}
