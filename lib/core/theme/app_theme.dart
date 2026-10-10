// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();
  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData light() => _build(Brightness.light);
  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
            seedColor: const Color(0xFFC01A76), brightness: brightness,)
        .copyWith(
      primary: dark ? const Color(0xFFFF83BC) : const Color(0xFFB21B65),
      secondary: dark ? const Color(0xFFC4A0FF) : const Color(0xFF6E35B5),
      surface: dark ? const Color(0xFF171A22) : Colors.white,
      onSurface: dark ? const Color(0xFFF3F4F8) : const Color(0xFF171B26),
      onSurfaceVariant:
          dark ? const Color(0xFFADB4C5) : const Color(0xFF596175),
      outlineVariant: dark ? const Color(0xFF303543) : const Color(0xFFE3E5ED),
    );
    final base = ThemeData(
        useMaterial3: true, brightness: brightness, colorScheme: scheme,);
    final radius =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return base.copyWith(
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0D1016) : const Color(0xFFF6F7FB),
      textTheme: base.textTheme.copyWith(
        headlineLarge: base.textTheme.headlineLarge
            ?.copyWith(fontSize: 32, fontWeight: FontWeight.w800, height: 1.25),
        headlineSmall: base.textTheme.headlineSmall
            ?.copyWith(fontSize: 25, fontWeight: FontWeight.w800, height: 1.35),
        titleLarge: base.textTheme.titleLarge
            ?.copyWith(fontSize: 21, fontWeight: FontWeight.w700, height: 1.35),
        titleMedium: base.textTheme.titleMedium
            ?.copyWith(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4),
        bodyMedium:
            base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.6),
        labelLarge: base.textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
      ),
      appBarTheme: AppBarTheme(
          backgroundColor:
              dark ? const Color(0xFF0D1016) : const Color(0xFFF6F7FB),
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
              color: scheme.onSurface,
              fontSize: 21,
              fontWeight: FontWeight.w800,),),
      cardTheme: CardThemeData(
          color: scheme.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: .65),),),),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC01A76),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: radius,),),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: radius,
              side: BorderSide(color: scheme.outlineVariant),),),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: scheme.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: scheme.outlineVariant),),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: scheme.outlineVariant),),),
      chipTheme: base.chipTheme.copyWith(
          side: BorderSide(color: scheme.outlineVariant),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          showCheckmark: false,),
      dialogTheme: DialogThemeData(
          backgroundColor: scheme.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scheme.surface,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),),
          showDragHandle: true,),
      dividerColor: scheme.outlineVariant,
    );
  }
}

extension DramaMeiTheme on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;
  Color get muted => palette.onSurfaceVariant;
  Color get gold => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFFF2CC76)
      : const Color(0xFF825600);
}
