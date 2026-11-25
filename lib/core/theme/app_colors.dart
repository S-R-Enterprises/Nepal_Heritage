import 'package:flutter/material.dart';

/// Palette sampled from the live Nepal Heritage web portal:
/// https://nepal-heritage.s-r-enterprises.bond/
///
/// The portal is a dark "glass and gold" theme: a near-black navy canvas,
/// translucent navy panels, cyan primary actions and amber/gold accents.
/// Serif headlines use Cinzel; body copy uses Outfit.
abstract final class AppColors {
  // Website palette -------------------------------------------------------
  static const background = Color(0xFF050814);
  static const surface = Color(0xFF0B1226);
  static const surfaceRaised = Color(0xFF101A35);
  static const surfaceDeep = Color(0xFF070C1A);

  static const cyan = Color(0xFF22D3EE);
  static const cyanDeep = Color(0xFF06B6D4);
  static const cyanDark = Color(0xFF0284C7);

  static const goldBright = Color(0xFFFBBF24);
  static const gold = Color(0xFFF59E0B);
  static const goldDark = Color(0xFFD97706);
  static const goldPale = Color(0xFFFEF08A);
  static const onGold = Color(0xFF060A17);

  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFFCBD5E1);
  static const muted = Color(0xFF94A3B8);
  static const outline = Color(0xFF233047);

  static const success = Color(0xFF10B981);
  static const danger = Color(0xFFEF4444);
  static const white = Color(0xFFFFFFFF);

  // Semantic aliases ------------------------------------------------------
  // These names are used throughout the app. They are kept so every screen
  // picks up the new theme without individual restyling.
  static const cream = background;
  static const creamLight = textSecondary;
  static const creamDark = surfaceRaised;

  static const forest = cyan;
  static const forestLight = cyanDeep;
  static const forestMuted = cyanDark;

  static const purple = gold;
  static const purpleAccent = goldBright;
  static const goldDeep = gold;

  static const sky = Color(0xFF38BDF8);
  static const skyDeep = cyanDark;
  static const ink = textPrimary;

  // Gradients -------------------------------------------------------------
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [background, Color(0xFF0F172A)],
  );

  static const cyanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cyanDeep, Color(0xFF0EA5E9)],
  );

  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldBright, gold, goldDark],
  );

  static const sunriseGradient = goldGradient;

  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [surface, Color(0xFF0F172A)],
  );

  // Compatibility names used by the camera / GPS / sync screens. They map to
  // the original light palette so those screens follow the restored theme.
  static const background = cream;
  static const surface = creamLight;
  static const surfaceRaised = creamDark;
  static const surfaceDeep = creamDark;
  static const cyan = forest;
  static const cyanDeep = forest;
  static const cyanDark = forestLight;
  static const goldBright = gold;
  static const goldDark = goldDeep;
  static const goldPale = Color(0xFFF3D98C);
  static const onGold = ink;
  static const textPrimary = ink;
  static const textSecondary = muted;
  static const cyanGradient = heroGradient;
  static const goldGradient = sunriseGradient;
  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [creamLight, creamDark],
  );

  static Color forCategory(String category) {
    switch (category) {
      case 'viewpoint':
        return sky;
      case 'temple':
        return gold;
      case 'eatery':
        return const Color(0xFF8B5CF6);
      case 'trail':
        return cyanDeep;
      default:
        return muted;
    }
  }
}
