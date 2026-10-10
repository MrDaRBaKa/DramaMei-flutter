// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers.dart';
import 'shared/widgets/demo_notice.dart';

import 'core/theme/app_theme.dart';
import 'shared/widgets/app_bottom_nav.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n/app_strings.dart';
import 'core/settings/ui_preferences.dart';

class DramaMeiApp extends ConsumerWidget {
  const DramaMeiApp({
    super.key,
    required this.router,
  });

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(uiPreferencesProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.t('DramaMei'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: preferences.theme,
      locale: preferences.locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      // A stable wrapper keeps normal system-bar contrast correct after route
      // transitions and appearance changes; the player's inner region overrides it.
      builder: _normalSystemUi,
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LocalDemoFrame(child: child),
      bottomNavigationBar: const AppBottomNav(),
    );
  }
}

/// Route-owned disclosure avoids reparenting the router during navigation.
/// Immersive player routes intentionally have their own compact disclosure.
class LocalDemoFrame extends ConsumerWidget {
  const LocalDemoFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isLocalDemoProvider)) return child;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const DemoNotice(),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Uses the same saved appearance for session loading and recoverable startup errors.
class StartupAppearance extends ConsumerWidget {
  const StartupAppearance({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(uiPreferencesProvider);
    return MaterialApp(
      onGenerateTitle: (context) => context.t('DramaMei'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: preferences.theme,
      locale: preferences.locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
      builder: _normalSystemUi,
    );
  }
}

Widget _normalSystemUi(BuildContext context, Widget? child) {
  final brightness = Theme.of(context).brightness;
  final icons =
      brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      systemNavigationBarIconBrightness: icons,
      statusBarBrightness: brightness,
    ),
    child: child!,
  );
}
