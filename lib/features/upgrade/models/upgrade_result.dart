import 'package:battlelingual/features/looby/models/lobby_hero.dart';

/// Result returned from the Upgrade screen back to the Lobby screen.
class UpgradeResult {
  final LobbyHero hero;
  final int coins;

  const UpgradeResult({
    required this.hero,
    required this.coins,
  });
}
