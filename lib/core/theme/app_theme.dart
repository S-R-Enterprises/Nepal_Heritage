import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.forest,
        onPrimary: AppColors.creamLight,
        primaryContainer: AppColors.forestLight,
        onPrimaryContainer: AppColors.creamLight,
        secondary: AppColors.purple,
        onSecondary: AppColors.creamLight,
        secondaryContainer: AppColors.purpleAccent,
        onSecondaryContainer: AppColors.white,
        tertiary: AppColors.gold,
        onTertiary: AppColors.ink,
        surface: AppColors.creamLight,
        onSurface: AppColors.ink,
        error: AppColors.danger,
        onError: AppColors.white,
        outline: AppColors.outline,
      ),
      scaffoldBackgroundColor: AppColors.cream,
      canvasColor: AppColors.cream,
      dividerColor: AppColors.outline,
    );

    final body = GoogleFonts.dmSansTextTheme(base.textTheme);
    final textTheme = body
        .copyWith(
          displayLarge: GoogleFonts.cormorantGaramond(
            fontSize: 52,
            fontWeight: FontWeight.w600,
            height: 1.02,
            color: AppColors.forest,
          ),
          displayMedium: GoogleFonts.cormorantGaramond(
            fontSize: 40,
            fontWeight: FontWeight.w600,
            height: 1.05,
            color: AppColors.forest,
          ),
          displaySmall: GoogleFonts.cormorantGaramond(
            fontSize: 32,
            fontWeight: FontWeight.w600,
            height: 1.1,
            color: AppColors.forest,
          ),
          headlineLarge: GoogleFonts.cormorantGaramond(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            height: 1.15,
            color: AppColors.ink,
          ),
          headlineMedium: GoogleFonts.cormorantGaramond(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: AppColors.ink,
          ),
          headlineSmall: GoogleFonts.dmSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          titleLarge: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          titleMedium: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          bodyLarge: GoogleFonts.dmSans(
            fontSize: 16,
            height: 1.5,
            color: AppColors.ink,
          ),
          bodyMedium: GoogleFonts.dmSans(
            fontSize: 14,
            height: 1.45,
            color: AppColors.ink,
          ),
          bodySmall: GoogleFonts.dmSans(
            fontSize: 12,
            height: 1.4,
            color: AppColors.muted,
          ),
          labelLarge: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
          labelMedium: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        )
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.forest);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.forest,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: AppColors.forest,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.creamLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.outline, width: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.creamLight,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            color: AppColors.creamLight,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: AppColors.forest, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.creamLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.creamLight,
        selectedColor: AppColors.forest,
        disabledColor: AppColors.creamDark,
        side: const BorderSide(color: AppColors.outline),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.creamLight,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.creamLight,
        surfaceTintColor: Colors.transparent,
        height: 72,
        indicatorColor: AppColors.gold.withValues(alpha: 0.55),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(color: AppColors.forest),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.forest, size: 24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.forest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.creamLight,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 0.8,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.forest,
        linearTrackColor: AppColors.creamDark,
      ),
    );
  }
}
