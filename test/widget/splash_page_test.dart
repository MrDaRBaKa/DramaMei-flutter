import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/features/splash/presentation/cinematic_vortex_splash.dart';
import 'package:dramamei/features/splash/presentation/splash_page.dart';
import 'package:dramamei/core/branding/brand_assets.dart';

void main() {
  test('splash animation stays within the startup target', () {
    expect(
      SplashPage.animationDuration,
      lessThanOrEqualTo(const Duration(milliseconds: 1500)),
    );
  });

  testWidgets('splash uses DramaMei and its approved tagline', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CinematicVortexSplash(progress: 1),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, BrandAssets.splashLogo);
    expect(image.semanticLabel, 'DramaMei. Short Dramas, Big Emotions');
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    expect(find.text('RetiredBrand'), findsNothing);
  });
}
