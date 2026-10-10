// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key});
  static const tabs = [
    ('Discover', '/discover', Icons.home_outlined, Icons.home_rounded),
    (
      'Shorts',
      '/shorts',
      Icons.play_circle_outline_rounded,
      Icons.play_circle_rounded
    ),
    (
      'Rewards',
      '/rewards',
      Icons.card_giftcard_outlined,
      Icons.card_giftcard_rounded
    ),
    (
      'My List',
      '/my-list',
      Icons.bookmark_outline_rounded,
      Icons.bookmark_rounded
    ),
    ('Profile', '/profile', Icons.person_outline_rounded, Icons.person_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final index = tabs.indexWhere((t) => location.startsWith(t.$2));
    final scheme = Theme.of(context).colorScheme;
    return NavigationBar(
      height: 72,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: .13),
      selectedIndex: index < 0 ? 0 : index,
      onDestinationSelected: (i) => context.go(tabs[i].$2),
      destinations: [
        for (final tab in tabs)
          NavigationDestination(
            icon: Icon(tab.$3),
            selectedIcon: Icon(tab.$4, color: scheme.primary),
            label: context.t(tab.$1),
          ),
      ],
    );
  }
}
