// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/discover/application/discover_notifier.dart';
import '../features/shorts/application/shorts_feed_notifier.dart';
import 'local_api_bootstrap.dart';
import '../features/discover/application/api_catalog_notifier.dart';

/// Kicks off Discover and Shorts feed loads during the splash animation.
void startAppWarmup(WidgetRef ref) {
  if (ref.read(isLocalApiProvider)) {
    unawaited(ref
        .read(apiCatalogNotifierProvider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace __) {}),);
    return;
  }
  unawaited(ref.read(discoverNotifierProvider.future));
  unawaited(ref.read(shortsFeedNotifierProvider.future));
}
