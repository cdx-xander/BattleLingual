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
  final String skillName;
  final String skillDescription;
  final IconData skillIcon;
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
    required this.skillName,
    required this.skillDescription,
    required this.skillIcon,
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
      skillName: skillName,
      skillDescription: skillDescription,
      skillIcon: skillIcon,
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
        'A brave knight who never backs down. A reliable hero for any adventure.',
    imagePath: AssetPaths.heroAldricGif,
    health: 850,
    defense: 120,
    damage: 180,
    skillName: 'Valor Strike',
    skillDescription: 'Deals damage to enemies in a small area.',
    skillIcon: Icons.flash_on_rounded,
    price: 500,
    isOwned: false,
  ),
  HeroShopItem(
    id: 'raven',
    name: 'Raven',
    rarity: HeroRarity.epic,
    description:
        'A crimson vanguard whose blazing resolve shields allies in battle.',
    imagePath: AssetPaths.heroRavenGif,
    health: 920,
    defense: 150,
    damage: 210,
    skillName: 'Crimson Guard',
    skillDescription: 'Raises a fiery barrier and counters incoming hits.',
    skillIcon: Icons.local_fire_department_rounded,
    price: 1200,
    isOwned: false,
  ),
  HeroShopItem(
    id: 'ryo',
    name: 'Ryo',
    rarity: HeroRarity.legendary,
    description:
        'A wandering monk who channels sacred wind into relentless strikes.',
    imagePath: AssetPaths.heroRyoGif,
    health: 980,
    defense: 145,
    damage: 290,
    skillName: 'Spirit Tempest',
    skillDescription: 'Strikes rapidly with sweeping wind shockwaves.',
    skillIcon: Icons.cyclone_rounded,
    price: 2000,
    isOwned: false,
  ),
];
