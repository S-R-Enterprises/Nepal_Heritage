import 'package:flutter/material.dart';

/// Himalayan theme tokens. Replace every old cream / forest-green / purple
/// colour in the app with one of these, so nothing is hard-coded in widgets.
abstract final class AppColors {
  // Base: navy, sky, snow
  static const navyDeep = Color(0xFF071C40); // darkest, gradients and overlays
  static const navy = Color(0xFF0B2A5B); // text, primary buttons, dark cards
  static const sky = Color(0xFF2F80D0); // links, highlights
  static const skyLight = Color(0xFF8EC3F2); // far mountains, placeholders
  static const glacier = Color(0xFFD6EAFF); // selected states, soft fills
  static const snow = Color(0xFFF5F9FF); // page background
  static const white = Color(0xFFFFFFFF); // cards

  // Accents: sunrise orange, prayer-flag yellow, Nepal-flag crimson
  static const orange = Color(0xFFE4580B); // main call to action
  static const sun = Color(0xFFFFC93C); // dates, badges on dark cards
  static const crimson = Color(0xFFB3123A); // Dashain, festival accents

  // Text and lines
  static const ink = navy;
  static const inkSoft = Color(0xFF5A6F8F); // secondary text
  static const line = Color(0xFFD3E2F3); // card borders and dividers

  // Status
  static const success = Color(0xFF1E8E5A);
  static const danger = Color(0xFFD64545);

  // Hidden-gem category chips (all pass contrast with white text)
  static const Map<String, Color> category = {
    'temple': Color(0xFF9A4A12),
    'eatery': Color(0xFFB3262E),
    'viewpoint': Color(0xFF1F6FBF),
    'craft': Color(0xFF0E7C7B),
    'other': navy,
  };

  static Color categoryColor(String key) =>
      category[key.toLowerCase()] ?? category['other']!;

  // --- Legacy token aliases ------------------------------------------------
  // The rest of the app still refers to the previous cream / forest / purple
  // names. Keeping them as aliases lets the whole UI pick up the palette above
  // without touching every widget. New code should use the tokens directly.
  static const cream = snow;
  static const creamLight = white;
  static const creamDark = glacier;
  static const forest = navy;
  static const forestLight = sky;
  static const forestMuted = inkSoft;
  static const purple = navyDeep;
  static const purpleAccent = orange;
  static const gold = sun;
  static const goldDeep = orange;
  static const skyDeep = sky;
  static const cyan = sky;
  static const cyanDeep = navy;
  static const cyanDark = navyDeep;
  static const goldBright = sun;
  static const goldDark = orange;
  static const goldPale = Color(0xFFFFD98A);
  static const muted = inkSoft;
  static const outline = line;
  static const background = snow;
  static const surface = white;
  static const surfaceRaised = snow;
  static const surfaceDeep = glacier;
  static const onGold = navy;
  static const textPrimary = ink;
  static const textSecondary = inkSoft;

  static const heroGradient = AppGradients.hero;
  static const sunriseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [orange, sun],
  );
  static const cyanGradient = AppGradients.hero;
  static const goldGradient = sunriseGradient;
  static const glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [white, glacier],
  );

  static Color forCategory(String category) => categoryColor(category);
}

abstract final class AppGradients {
  /// Profile header, tickets banner, generic hero cards.
  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.navyDeep, AppColors.navy, AppColors.sky],
  );

  /// Festival cards. Cycle by index so the list is not one flat colour.
  static const festivalBlue = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.navyDeep, Color(0xFF14468F), AppColors.sky],
  );

  static const festivalSunrise = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6E0F2E), AppColors.crimson, AppColors.orange],
  );

  static const festivals = [festivalBlue, festivalSunrise];

  static LinearGradient festival(int index) =>
      festivals[index % festivals.length];

  /// Replaces the old gold image placeholder on site, gem and ticket cards.
  static const placeholder = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.glacier, AppColors.skyLight],
  );
}
