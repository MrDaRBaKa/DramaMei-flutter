// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import '../../core/error/friendly_error.dart';
import '../../core/l10n/app_strings.dart';
import 'premium_widgets.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final FriendlyError error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
        title: error.title,
        message: error.message,
        icon: Icons.cloud_off_outlined,
        action: onRetry == null
            ? null
            : FilledButton(onPressed: onRetry, child: const LText('Try again')),
      );
}
