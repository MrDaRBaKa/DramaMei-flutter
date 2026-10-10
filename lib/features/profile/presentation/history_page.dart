// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'demo_watch_history.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LText('Watch history')),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: const [
            NoticeCard(
              title: 'Continue watching',
              message: 'Play a free or unlocked episode to begin.',
              icon: Icons.history_rounded,
            ),
            SizedBox(height: 20),
            PremiumCard(child: DemoWatchHistory(showHeading: false)),
          ],
        ),
      );
}
