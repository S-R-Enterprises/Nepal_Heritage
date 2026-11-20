import 'package:flutter/material.dart';

abstract final class AppColors {
  static const cream = Color(0xFFFAF0DC);
  static const creamLight = Color(0xFFFFF9EE);
  static const creamDark = Color(0xFFF1E4C9);
  static const forest = Color(0xFF204020);
  static const forestLight = Color(0xFF2F5A2F);
  static const forestMuted = Color(0xFF4B6B4B);
  static const purple = Color(0xFF402050);
  // Darkened from #9060E0 so white text on it reaches WCAG AA (6.6:1).
  static const purpleAccent = Color(0xFF6D3FC4);
  static const gold = Color(0xFFF0C050);
  // Darkened from #B98A1E for AA text contrast on cream (5.1:1).
  static const goldDeep = Color(0xFF8A6410);
  static const sky = Color(0xFF90C0F0);
  // Darkened from #4080D0 for AA text contrast on cream (6.2:1).
  static const skyDeep = Color(0xFF2D5F9E);
  static const ink = Color(0xFF211D15);
  static const muted = Color(0xFF6D6455);
  static const outline = Color(0xFFD8C9AC);
  static const success = Color(0xFF2E7D32);
  static const danger = Color(0xFFB3261E);
  static const white = Color(0xFFFFFFFF);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [forest, purple],
  );

  static const sunriseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, Color(0xFFF3D98C)],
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
        return skyDeep;
      case 'temple':
        return goldDeep;
      case 'eatery':
        return purpleAccent;
      case 'trail':
        return forestLight;
      default:
        return muted;
    }
  }
}
