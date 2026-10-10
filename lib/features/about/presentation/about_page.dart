// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/branding/brand_contacts.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/premium_widgets.dart';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(brandContactsProvider);
    return Scaffold(
      appBar: AppBar(title: const LText('About DramaMei')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BrandMark(size: 100),),
          const SizedBox(height: 18),
          Text(context.t('DramaMei'),
              style: Theme.of(context).textTheme.headlineLarge,),
          const SizedBox(height: 8),
          const LText('Short Dramas, Big Emotions'),
          const SizedBox(height: 18),
          const LText('App version'),
          const Text(
              '${String.fromEnvironment('FLUTTER_BUILD_NAME', defaultValue: '0.1.0')} (${String.fromEnvironment('FLUTTER_BUILD_NUMBER', defaultValue: '3')})',),
          const SectionHeading('Support'),
          if (contacts.isEmpty)
            const PremiumCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  LText('DramaMei Support'),
                  SizedBox(height: 8),
                  LText('Contact details are currently unavailable.'),
                ],),),
          for (final contact in contacts)
            ListTile(
                title: Text(contact.label),
                subtitle: SelectableText(contact.address.toString(),
                    textDirection: TextDirection.ltr,),),
          const SizedBox(height: 16),
          ExpansionTile(
            title: const LText('Legal information'),
            children: [
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const LText('Open-source licenses'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: context.t('DramaMei'),
                  applicationLegalese: context
                      .t('Copyright © 2026 DramaMei. All rights reserved.'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
