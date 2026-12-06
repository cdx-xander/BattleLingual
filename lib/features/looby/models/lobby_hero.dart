import 'package:battlelingual/core/constants/asset_paths.dart';

/// Hero metadata, standing GIF configuration, and upgrade progression for the Lobby screen.
class LobbyHero {
  static const int maxLevel = 10;
  static const double healthPerLevel = 35;
  static const double defensePerLevel = 8;
  static const double attackPerLevel = 8;
  static const int baseUpgradeCost = 250;

  final String id;
  final String name;
  final String gifPath;
  final String walkSheetPath;
  final int level;
  final double health;
  final double maxHealth;
  final double defense;
  final double maxDefense;
  final double attack;
  final double maxAttack;

  const LobbyHero({
    required this.id,
    required this.name,
    required this.gifPath,
    this.walkSheetPath = AssetPaths.heroAldricWalkSheet,
    this.level = 1,
    required this.health,
    this.maxHealth = 1200,
    required this.defense,
    this.maxDefense = 200,
    required this.attack,
    this.maxAttack = 300,
  });

  bool get isMaxLevel => level >= maxLevel;

  int get upgradeCost => level * baseUpgradeCost;

  LobbyHero upgraded() {
    if (isMaxLevel) return this;
    return LobbyHero(
      id: id,
      name: name,
      gifPath: gifPath,
      walkSheetPath: walkSheetPath,
      level: level + 1,
      health: (health + healthPerLevel).clamp(0, maxHealth),
      maxHealth: maxHealth,
      defense: (defense + defensePerLevel).clamp(0, maxDefense),
      maxDefense: maxDefense,
      attack: (attack + attackPerLevel).clamp(0, maxAttack),
      maxAttack: maxAttack,
    );
  }
}

/// Heroes that currently have standing GIFs in assets/images/hero/hero_gif.
const List<LobbyHero> defaultLobbyHeroes = [
  LobbyHero(
    id: 'aldric',
    name: 'Aldric',
    gifPath: AssetPaths.heroAldricGif,
    walkSheetPath: AssetPaths.heroAldricWalkSheet,
    health: 850,
    defense: 120,
    attack: 180,
  ),
  LobbyHero(
    id: 'darius',
    name: 'Darius',
    gifPath: AssetPaths.heroDariusGif,
    walkSheetPath: AssetPaths.heroDariusWalkSheet,
    health: 720,
    defense: 105,
    attack: 225,
  ),
  LobbyHero(
    id: 'elara',
    name: 'Elara',
    gifPath: AssetPaths.heroElaraGif,
    walkSheetPath: AssetPaths.heroElaraWalkSheet,
    health: 740,
    defense: 95,
    attack: 260,
  ),
  LobbyHero(
    id: 'lyra',
    name: 'Lyra',
    gifPath: AssetPaths.heroLyraGif,
    walkSheetPath: AssetPaths.heroLyraWalkSheet,
    health: 680,
    defense: 90,
    attack: 240,
  ),
  LobbyHero(
    id: 'ryo',
    name: 'Ryo',
    gifPath: AssetPaths.heroRyoGif,
    walkSheetPath: AssetPaths.heroRyoWalkSheet,
    health: 980,
    defense: 145,
    attack: 290,
  ),
  LobbyHero(
    id: 'scarlet',
    name: 'Scarlet',
    gifPath: AssetPaths.heroRavenGif,
    walkSheetPath: AssetPaths.heroScarletWalkSheet,
    health: 920,
    defense: 150,
    attack: 210,
  ),
  LobbyHero(
    id: 'serphine',
    name: 'Serphine',
    gifPath: AssetPaths.heroSeraphineGif,
    walkSheetPath: AssetPaths.heroSeraphineWalkSheet,
    health: 920,
    defense: 150,
    attack: 210,
  ),
];
