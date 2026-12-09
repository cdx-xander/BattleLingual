import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:flutter/material.dart';

/// Filter tabs displayed above the hero selection grid.
enum HeroShopFilter {
  all,
  available,
  owned,
}

/// Rarity tiers for shop heroes, mapped to the app color scheme.
enum HeroRarity {
  common,
  rare,
  epic,
  legendary,
}

extension HeroRarityStyle on HeroRarity {
  String get label {
    switch (this) {
      case HeroRarity.common:
        return 'COMMON';
      case HeroRarity.rare:
        return 'RARE';
      case HeroRarity.epic:
        return 'EPIC';
      case HeroRarity.legendary:
        return 'LEGENDARY';
    }
  }

  List<Color> get badgeColors {
    switch (this) {
      case HeroRarity.common:
        return [AppColors.statsBg, AppColors.backgroundDark];
      case HeroRarity.rare:
        return [AppColors.primaryBlueLight, AppColors.primaryBlue];
      case HeroRarity.epic:
        return [AppColors.highlightMagenta, AppColors.backgroundMid];
      case HeroRarity.legendary:
        return [AppColors.accentGold, AppColors.accentAmber];
    }
  }

  Color get accentColor {
    switch (this) {
      case HeroRarity.common:
        return AppColors.textPrimary;
      case HeroRarity.rare:
        return AppColors.highlightCyan;
      case HeroRarity.epic:
        return AppColors.highlightMagenta;
      case HeroRarity.legendary:
        return AppColors.accentGold;
    }
  }
}

/// Immutable hero entry used to populate the Hero Shop with default data.
class HeroShopItem {
  final String id;
  final String name;
  final HeroRarity rarity;
  final String description;
  final String imagePath;
  final int health;
  final int defense;
  final int damage;
  final String loreTitle;
  final String backgroundHistory;
  final IconData loreIcon;
  final int price;
  final bool isOwned;

  const HeroShopItem({
    required this.id,
    required this.name,
    required this.rarity,
    required this.description,
    required this.imagePath,
    required this.health,
    required this.defense,
    required this.damage,
    required this.loreTitle,
    required this.backgroundHistory,
    required this.loreIcon,
    required this.price,
    this.isOwned = false,
  });

  HeroShopItem copyWith({bool? isOwned}) {
    return HeroShopItem(
      id: id,
      name: name,
      rarity: rarity,
      description: description,
      imagePath: imagePath,
      health: health,
      defense: defense,
      damage: damage,
      loreTitle: loreTitle,
      backgroundHistory: backgroundHistory,
      loreIcon: loreIcon,
      price: price,
      isOwned: isOwned ?? this.isOwned,
    );
  }
}

/// Default raw hero roster for the Hero Shop screen.
const List<HeroShopItem> defaultHeroShopItems = [
  HeroShopItem(
    id: 'aldric',
    name: 'Aldric',
    rarity: HeroRarity.common,
    description:
        'Sworn defender of the Frontier Citadel and guardian of lost libraries.',
    imagePath: AssetPaths.heroAldricGif,
    health: 850,
    defense: 120,
    damage: 180,
    loreTitle: 'Knight of the Dawn Watch',
    backgroundHistory:
        'Born in the quiet borderlands of Valen, Aldric was raised among scribes and fortress sentries. When creeping ink-beasts began erasing ancient lexicons across the realm, he took up his father’s crest to safeguard every scholar traveling the roads.',
    loreIcon: Icons.auto_stories_rounded,
    price: 500,
    isOwned: true,
  ),
  HeroShopItem(
    id: 'raven',
    name: 'Raven',
    rarity: HeroRarity.epic,
    description:
        'A former royal courier who braved volcanic passes to unite distant provinces.',
    imagePath: AssetPaths.heroRavenGif,
    health: 920,
    defense: 150,
    damage: 210,
    loreTitle: 'Keeper of the Ember Seal',
    backgroundHistory:
        'After surviving the collapse of the Ember Watchtower, Raven spent years charting forgotten desert ruins and deciphering weathered stone tablets. She joined the guild to ensure no kingdom’s history fades into silence again.',
    loreIcon: Icons.history_edu_rounded,
    price: 1200,
    isOwned: false,
  ),
  HeroShopItem(
    id: 'ryo',
    name: 'Ryo',
    rarity: HeroRarity.legendary,
    description:
        'A wandering chronicle monk from the Mistral Peaks who preserves spoken tongues.',
    imagePath: AssetPaths.heroRyoGif,
    health: 980,
    defense: 145,
    damage: 290,
    loreTitle: 'Pilgrim of the Wind Pagoda',
    backgroundHistory:
        'Trained since childhood in the cliffside cloisters of the Mistral Peaks, Ryo walked a thousand leagues collecting folktales, proverbs, and songs from highland villages before answering BattleLingual’s call to arms.',
    loreIcon: Icons.menu_book_rounded,
    price: 2000,
    isOwned: false,
  ),
];
