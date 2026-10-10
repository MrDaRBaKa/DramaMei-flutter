// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/error/friendly_error.dart';
import '../../../core/providers.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/api_catalog_notifier.dart';
import '../../series_detail/application/series_detail_notifier.dart';
import 'catalog_layout.dart';

class ApiCatalogView extends ConsumerWidget {
  const ApiCatalogView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(apiCatalogNotifierProvider);
    return Scaffold(
      appBar: AppBar(
        title: const BrandHeader(),
        actions: [
          IconButton(
            tooltip: context.t('Refresh catalog'),
            onPressed: () => ref.invalidate(apiCatalogNotifierProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: context.t('Settings'),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: async.when(
        skipLoadingOnRefresh: false,
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: friendlyErrorFor(e),
          onRetry: () => ref.invalidate(apiCatalogNotifierProvider),
        ),
        data: (state) => CatalogLayout(
          localizeContent: false,
          series: state.page.items,
          refresh: () => ref
              .read(apiCatalogNotifierProvider.notifier)
              .load(category: state.category),
          more: state.page.hasNext
              ? () => ref
                  .read(apiCatalogNotifierProvider.notifier)
                  .load(category: state.category, more: true)
              : null,
          categories: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              children: [
                ChoiceChip(
                  label: const LText('All'),
                  selected: state.category == null,
                  onSelected: (_) =>
                      ref.read(apiCatalogNotifierProvider.notifier).load(),
                ),
                for (final c in state.categories)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ChoiceChip(
                      label: Text(
                        context.strings.arabic && c.arabic?.isNotEmpty == true
                            ? c.arabic!
                            : c.name,
                      ),
                      selected: state.category == c.slug,
                      onSelected: (_) => ref
                          .read(
                            apiCatalogNotifierProvider.notifier,
                          )
                          .load(category: c.slug),
                    ),
                  ),
              ],
            ),
          ),
          open: (s) {
            ref.invalidate(seriesDetailNotifierProvider(s.id));
            ref.invalidate(episodeTitleProvider);
            context.push('/series/${s.id}');
          },
        ),
      ),
    );
  }
}
