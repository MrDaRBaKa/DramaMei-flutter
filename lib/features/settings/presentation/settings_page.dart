// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/settings/ui_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/premium_widgets.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(uiPreferencesProvider);
    final notifier = ref.read(uiPreferencesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const LText('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            context.t('Make DramaMei yours.'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            context.t('Changes apply immediately.'),
            style: TextStyle(color: context.muted),
          ),
          const SectionHeading('Language'),
          PremiumCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final entry in <String?, String>{
                  null: 'Device language',
                  'en': 'English',
                  'ar': 'Arabic',
                }.entries)
                  ListTile(
                    key: ValueKey('language-${entry.key ?? 'device'}'),
                    leading: Icon(
                      preferences.language == entry.key
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: preferences.language == entry.key
                          ? context.palette.primary
                          : context.muted,
                    ),
                    title: Text(context.t(entry.value)),
                    onTap: () => notifier.select(
                      language: entry.key,
                      deviceLanguage: entry.key == null,
                    ),
                  ),
              ],
            ),
          ),
          const SectionHeading('Appearance'),
          PremiumCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final mode in ThemeMode.values)
                  ListTile(
                    key: ValueKey('theme-${mode.name}'),
                    leading: Icon(
                      mode == ThemeMode.dark
                          ? Icons.dark_mode_outlined
                          : mode == ThemeMode.light
                              ? Icons.light_mode_outlined
                              : Icons.brightness_auto_outlined,
                    ),
                    title: LText(
                      mode == ThemeMode.dark
                          ? 'Dark'
                          : mode == ThemeMode.light
                              ? 'Light'
                              : 'System',
                    ),
                    trailing: preferences.theme == mode
                        ? Icon(
                            Icons.check_circle,
                            color: context.palette.primary,
                          )
                        : null,
                    onTap: () => notifier.select(theme: mode),
                  ),
              ],
            ),
          ),
          if (preferences.failed) ...[
            const SizedBox(height: 14),
            const NoticeCard(
              title: 'Something went wrong',
              message: 'Preferences could not be saved. Try again.',
            ),
          ],
          const SectionHeading('Privacy & playback'),
          const NoticeCard(
            title: 'Account preferences',
            message: 'No account data is stored in appearance preferences.',
            icon: Icons.shield_outlined,
          ),
          ListTile(
            key: const ValueKey('about-dramamei'),
            leading: const Icon(Icons.info_outline),
            title: const LText('About DramaMei'),
            onTap: () => context.push('/about'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
