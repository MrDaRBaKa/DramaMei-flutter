// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'demo_poster_art.dart';

/// Supports bundled artwork without involving the network-image cache.
class CatalogImage extends StatelessWidget {
  const CatalogImage({super.key, required this.url, this.fit = BoxFit.cover});
  final String url;
  final BoxFit fit;

  Widget _error(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(
            child: Icon(Icons.movie_outlined,
                color: Theme.of(context).colorScheme.onSurfaceVariant,),),
      );
  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _error(context);
    for (final story in ['lantern', 'clock', 'letters']) {
      if (url == 'asset://assets/demo/$story.png') {
        return DemoPosterArt(story: story);
      }
    }
    if (url.startsWith('asset://')) {
      return Image.asset(
        url.substring(8),
        fit: fit,
        errorBuilder: (_, __, ___) => _error(context),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (_, __) => _error(context),
      errorWidget: (_, __, ___) => _error(context),
    );
  }
}
