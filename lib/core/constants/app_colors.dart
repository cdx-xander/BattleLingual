import 'package:flutter/material.dart';

/// Polished Medieval Fantasy RPG palette: royal twilight stone, aged bronze/gold
/// trim, warm parchment ink, emerald moss, and arcane cyan accents.
class AppColors {
  AppColors._();

  // Royal twilight stone & iron backgrounds
  static const Color backgroundDark = Color(0xFF120D22);
  static const Color backgroundMid = Color(0xFF231942);
  static const Color surfaceSlate = Color(0xFF2C2052);
  static const Color surfaceGlass = Color(0xE6181130);

  // Brand & medieval accents
  static const Color primaryBlue = Color(0xFF2B4C8C);
  static const Color primaryBlueLight = Color(0xFF4C80D6);
  static const Color accentGold = Color(0xFFF0BE4B);
  static const Color accentAmber = Color(0xFFDD7B28);

  // Arcane & status highlights
  static const Color highlightCyan = Color(0xFF56CCF2);
  static const Color highlightMagenta = Color(0xFFBD589B);

  static const Color error = Color(0xFFD63846);
  static const Color success = Color(0xFF4C9A52);

  // Warm parchment & oak ink
  static const Color surfaceParchment = Color(0xFFF3E2B8);
  static const Color surfaceBorder = Color(0xFF7B4F24);
  static const Color textOnParchment = Color(0xFF3E240D);

  // Typography
  static const Color textPrimary = Color(0xFFFDF8EE);
  static const Color textMuted = Color(0xFFC5BDD6);

  // Carved stone-slate & sapphire plaque fills
  static const Color buttonBlueLight = Color(0xFF253A6E);
  static const Color buttonBlueMid = Color(0xFF17244A);
  static const Color buttonBlueDark = Color(0xFF0D142B);

  static const Color buttonCyan = Color(0xFF1FA2C4);

  // Burnished brass & gold trim stops
  static const Color buttonGoldDark = Color(0xFF8E5B1A);
  static const Color buttonGoldMid = Color(0xFFC98B2B);
  static const Color buttonGold = Color(0xFFF2BE46);
  static const Color buttonGoldLight = Color(0xFFFFE796);

  static const Color statsBg = Color(0xFF2A2438);
  static const Color buttonShadow = Color(0xA606040D);

  static const Color borderSubtle = Color(0x809E7232);
  static const Color borderGlow = Color(0xCCF2BE46);

  static const List<Color> paintedBorderColor = [
    AppColors.buttonGoldDark,
    AppColors.buttonGoldMid,
    AppColors.buttonGold,
    AppColors.buttonGoldLight,
    AppColors.buttonGold,
    AppColors.buttonGoldMid,
    AppColors.buttonGoldDark,
  ];

  static const List<Color> paintedBackgroundColor = [
    AppColors.buttonBlueLight,
    AppColors.buttonBlueMid,
    AppColors.buttonBlueDark,
  ];

  static const List<Color> paintedGoldBackgroundColor = [
    AppColors.buttonGoldLight,
    AppColors.buttonGold,
    AppColors.buttonGoldDark,
  ];
}
