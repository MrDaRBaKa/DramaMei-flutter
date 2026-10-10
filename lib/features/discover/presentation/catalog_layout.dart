// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/series.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../shared/widgets/catalog_image.dart';
import 'series_card.dart';

class CatalogLayout extends StatefulWidget {
  const CatalogLayout({
    super.key,
    required this.series,
    required this.categories,
    required this.open,
    this.refresh,
    this.more,
    this.localizeContent = true,
  });
  final bool localizeContent;
  final List<Series> series;
  final Widget categories;
  final ValueChanged<Series> open;
  final Future<void> Function()? refresh;
  final VoidCallback? more;
  @override
  State<CatalogLayout> createState() => _CatalogLayoutState();
}

class _CatalogLayoutState extends State<CatalogLayout> {
  String _query = '';
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.series
        .where(
          (s) =>
              s.title.toLowerCase().contains(_query.toLowerCase()) ||
              (widget.localizeContent ? context.t(s.title) : s.title)
                  .contains(_query),
        )
        .toList();
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('Your next story starts here.'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: context.t(
                      widget.localizeContent
                          ? 'Search stories'
                          : 'Search loaded stories',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: context.t('Clear search'),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: widget.categories),
        if (_query.isEmpty && rows.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: SizedBox(
                height: 200 * MediaQuery.textScalerOf(context).scale(1),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Material(
                    child: InkWell(
                      onTap: () => widget.open(rows.first),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CatalogImage(url: rows.first.coverUrl),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xE5101320),
                                  Color(0x94101320),
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  context.t(
                                    'Handpicked stories',
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFFF2CC76),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.localizeContent
                                      ? context.t(rows.first.title)
                                      : rows.first.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      context.t('Watch now'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: SectionHeading(
              'Explore the collection',
              trailing: IconButton(
                tooltip: context.t('Wallet'),
                onPressed: () => context.push('/wallet'),
                icon: Icon(
                  Icons.toll_outlined,
                  color: context.gold,
                ),
              ),
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: _query.isEmpty
                  ? 'No published series yet.'
                  : 'No matching stories',
              message: 'Try another title or category.',
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) => SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: constraints.crossAxisExtent < 350 ? 2 : 3,
                mainAxisSpacing: 18,
                crossAxisSpacing: 12,
                childAspectRatio: .55,
              ),
              itemCount: rows.length,
              itemBuilder: (context, index) => SeriesCard(
                localizeContent: widget.localizeContent,
                series: rows[index],
                onTap: () => widget.open(rows[index]),
              ),
            ),
          ),
        ),
        if (widget.more != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: OutlinedButton(
                onPressed: widget.more,
                child: const LText('Load more'),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
    return widget.refresh == null
        ? scroll
        : RefreshIndicator(onRefresh: widget.refresh!, child: scroll);
  }
}
