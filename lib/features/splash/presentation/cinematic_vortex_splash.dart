// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';
import '../../../core/branding/brand_assets.dart';
import '../../../core/l10n/app_strings.dart';

/// The supplied brand lockup, with a restrained entrance animation.
/// Retains its existing type name for callers; no old ring/play painter remains.
class CinematicVortexSplash extends StatelessWidget {
  const CinematicVortexSplash({super.key, required this.progress});
  final double progress;
  static const Color background = Color(0xFF090412);
  @override
  Widget build(BuildContext context) {
    final entrance =
        Curves.easeOutCubic.transform((progress / .55).clamp(0.0, 1.0));
    return ColoredBox(
      color: background,
      child: Center(
        child: Opacity(
          opacity: entrance,
          child: Transform.scale(
            scale: .92 + .08 * entrance,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 280, maxHeight: 420),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Image.asset(
                      BrandAssets.splashLogo,
                      fit: BoxFit.contain,
                      semanticLabel:
                          '${context.t('DramaMei')}. ${context.t('Short Dramas, Big Emotions')}',
                    ),
                  ),
                  if (context.strings.arabic) ...[
                    const SizedBox(height: 10),
                    Text(context.t('Short Dramas, Big Emotions'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFFEEE5F8), fontSize: 13,),),
                  ],
                ],),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
