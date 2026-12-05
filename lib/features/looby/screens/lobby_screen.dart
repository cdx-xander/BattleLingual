import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/models/lobby_hero.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:battlelingual/features/looby/widgets/lobby_hero_sprite.dart';
import 'package:flutter/material.dart';

import '../widgets/lobby_buttons.dart';
import '../widgets/lobby_character_stats.dart';
import '../widgets/lobby_currency_section.dart';
import '../widgets/lobby_player_profile.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final List<LobbyHero> _heroes = defaultLobbyHeroes;
  int _currentHeroIndex = 0;

  @override
  void initState() {
    super.initState();
    for (final hero in _heroes) {
      LobbyHeroSprite.preload(hero.standingSpritePath);
    }
  }

  void _previousHero() {
    setState(() {
      _currentHeroIndex =
          (_currentHeroIndex - 1 + _heroes.length) % _heroes.length;
    });
  }

  void _nextHero() {
    setState(() {
      _currentHeroIndex = (_currentHeroIndex + 1) % _heroes.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final currentHero = _heroes[_currentHeroIndex];

    return Stack(
      children: [
        // BACKGROUND
        const LobbyBackground(),

        // CENTER HERO STANDING SPRITE (20% top gap, 10% bottom gap)
        Positioned(
          top: screenHeight * 0.20,
          bottom: screenHeight * 0.10,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: LobbyHeroSprite(hero: currentHero),
            ),
          ),
        ),

        // PLAYER PROFILE
        Positioned(
          top: ResponsiveUtils.height(context, 20),
          left: ResponsiveUtils.width(context, 20),
          width: ResponsiveUtils.width(context, 220),
          height: ResponsiveUtils.height(context, 70),
          child: const LobbyPlayerProfile(
            username: 'Alexander',
            currentExp: 200,
            maxExp: 500,
            profileImage: AssetPaths.profileImage,
          ),
        ),

        // CHARACTER STATS
        Positioned(
          top: ResponsiveUtils.height(context, 110),
          left: ResponsiveUtils.width(context, 30),
          width: ResponsiveUtils.width(context, 170),
          height: ResponsiveUtils.height(context, 170),
          child: LobbyCharacterStats(
            characterName: currentHero.name,
            currentAttack: currentHero.attack,
            currentDefense: currentHero.defense,
            currentHealth: currentHero.health,
            maxAttack: currentHero.maxAttack,
            maxDefense: currentHero.maxDefense,
            maxHealth: currentHero.maxHealth,
          ),
        ),

        // CURRENCY
        Positioned(
          top: ResponsiveUtils.height(context, 20),
          right: ResponsiveUtils.width(context, 70),
          height: ResponsiveUtils.height(context, 45),
          child: const LobbyCurrencySection(
            coinAmount: '1000000000',
            gemAmount: '100',
          ),
        ),

        // BUTTONS
        LobbyButtons(
          onSettingsPressed: () {
            // TODO: Navigate to settings
          },
          onShopPressed: () {
            Navigator.pushNamed(context, AppRoutes.shop);
          },
          onAchievementsPressed: () {
            Navigator.pushNamed(context, AppRoutes.achievements);
          },
          onLibraryPressed: () {
            Navigator.pushNamed(context, AppRoutes.library);
          },
          onUpgradePressed: () {
            // TODO: Navigate to upgrade
          },
          onPlayPressed: () {
            // TODO: Navigate to battle
          },
          onLeftPressed: _previousHero,
          onRightPressed: _nextHero,
        ),
      ],
    );
  }
}
