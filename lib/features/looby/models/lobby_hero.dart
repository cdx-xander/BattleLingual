import 'package:battlelingual/core/constants/asset_paths.dart';

/// Hero metadata and standing sprite sheet configuration for the Lobby screen.
class LobbyHero {
  final String id;
  final String name;
  final String standingSpritePath;
  final int columns;
  final int rows;
  final int frameCount;
  final double health;
  final double maxHealth;
  final double defense;
  final double maxDefense;
  final double attack;
  final double maxAttack;

  const LobbyHero({
    required this.id,
    required this.name,
    required this.standingSpritePath,
    this.columns = 6,
    this.rows = 2,
    this.frameCount = 12,
    required this.health,
    this.maxHealth = 1200,
    required this.defense,
    this.maxDefense = 200,
    required this.attack,
    this.maxAttack = 300,
  });
}

/// Heroes that currently have standing sprite sheets in assets/images/hero/sprite/standing.
const List<LobbyHero> defaultLobbyHeroes = [
  LobbyHero(
    id: 'aldric',
    name: 'Aldric',
    standingSpritePath: AssetPaths.heroAldricStanding,
    columns: 6,
    rows: 2,
    frameCount: 12,
    health: 850,
    defense: 120,
    attack: 180,
  ),
  LobbyHero(
    id: 'darius',
    name: 'Darius',
    standingSpritePath: AssetPaths.heroDariusStanding,
    columns: 6,
    rows: 2,
    frameCount: 12,
    health: 720,
    defense: 105,
    attack: 225,
  ),
];
